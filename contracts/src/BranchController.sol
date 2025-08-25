// contracts/src/BranchController.sol
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "@openzeppelin/contracts/utils/Pausable.sol";

/**
 * @title BranchController
 * @notice 병렬 현실 브랜치를 관리하는 핵심 컨트랙트
 * @dev Monad의 병렬 실행을 위해 상태를 브랜치별로 분리
 */
contract BranchController is Ownable, ReentrancyGuard, Pausable {
    // ========== 구조체 정의 ==========

    struct Branch {
        uint256 id; // 브랜치 고유 ID
        bytes32 condition; // 브랜치 조건 해시
        uint256 probability; // 현재 확률 (basis points, 10000 = 100%)
        address poolAddress; // 연결된 AMM 풀 주소
        uint256 totalLiquidity; // 총 유동성 (MON)
        bool isActive; // 활성 상태
        uint256 createdAt; // 생성 시간
        address creator; // 생성자 주소
    }

    struct Position {
        uint256 branchId; // 브랜치 ID
        uint256 amount; // 포지션 크기
        uint256 entryPrice; // 진입 가격
        uint256 timestamp; // 포지션 오픈 시간
    }

    // ========== 상태 변수 ==========

    // 브랜치별로 분리된 스토리지 (병렬 실행 최적화)
    mapping(uint256 => Branch) public branches;
    mapping(address => mapping(uint256 => Position)) public positions;
    mapping(uint256 => uint256[]) public childBranches;

    uint256 public nextBranchId = 1;
    uint256 public constant MAX_BRANCHES_PER_EVENT = 1000;
    uint256 public constant MIN_LIQUIDITY = 0.1 ether;
    uint256 public constant CREATION_FEE = 0.01 ether;

    // ========== 이벤트 ==========

    event BranchCreated(
        uint256 indexed branchId,
        address indexed creator,
        bytes32 condition,
        uint256 initialLiquidity
    );

    event BranchCollapsed(
        uint256 indexed branchId,
        uint256[] survivingBranches,
        uint256 redistributedAmount
    );

    event PositionOpened(
        address indexed user,
        uint256 indexed branchId,
        uint256 amount,
        uint256 price
    );

    event LiquidityAdded(
        uint256 indexed branchId,
        address indexed provider,
        uint256 amount
    );

    // ========== 수정자 ==========

    modifier branchExists(uint256 branchId) {
        require(branches[branchId].id != 0, "Branch does not exist");
        _;
    }

    modifier branchActive(uint256 branchId) {
        require(branches[branchId].isActive, "Branch is not active");
        _;
    }

    // ========== 생성자 ==========

    constructor() Ownable(msg.sender) {
        // 초기 설정 (필요시)
    }

    // ========== 외부 함수 ==========

    /**
     * @notice 새로운 브랜치 생성
     * @param condition 브랜치 조건 (예: "ETH > $3000")
     * @param initialProbability 초기 확률 (basis points)
     * @return branchId 생성된 브랜치 ID
     */
    function createBranch(
        bytes32 condition,
        uint256 initialProbability
    ) external payable nonReentrant whenNotPaused returns (uint256) {
        // 검증
        require(
            msg.value >= MIN_LIQUIDITY + CREATION_FEE,
            "Insufficient payment"
        );
        require(
            initialProbability > 0 && initialProbability <= 10000,
            "Invalid probability"
        );

        // 브랜치 ID 할당
        uint256 branchId = nextBranchId++;

        // 브랜치 생성 (상태 쓰기 최소화)
        Branch storage newBranch = branches[branchId];
        newBranch.id = branchId;
        newBranch.condition = condition;
        newBranch.probability = initialProbability;
        newBranch.totalLiquidity = msg.value - CREATION_FEE;
        newBranch.isActive = true;
        newBranch.createdAt = block.timestamp;
        newBranch.creator = msg.sender;

        // TODO: 실제 구현시 CREATE2로 풀 배포
        // newBranch.poolAddress = deployPool(branchId);

        // 이벤트 발생
        emit BranchCreated(
            branchId,
            msg.sender,
            condition,
            msg.value - CREATION_FEE
        );

        return branchId;
    }

    /**
     * @notice 포지션 오픈
     * @param branchId 대상 브랜치 ID
     */
    function openPosition(
        uint256 branchId
    )
        external
        payable
        nonReentrant
        branchExists(branchId)
        branchActive(branchId)
    {
        require(msg.value > 0, "Invalid amount");

        // 포지션 업데이트 (사용자별 분리된 스토리지)
        Position storage pos = positions[msg.sender][branchId];

        if (pos.amount == 0) {
            // 새 포지션
            pos.branchId = branchId;
            pos.amount = msg.value;
            pos.entryPrice = getCurrentPrice(branchId);
            pos.timestamp = block.timestamp;
        } else {
            // 기존 포지션 추가
            uint256 newTotal = pos.amount + msg.value;
            pos.entryPrice =
                (pos.entryPrice *
                    pos.amount +
                    getCurrentPrice(branchId) *
                    msg.value) /
                newTotal;
            pos.amount = newTotal;
        }

        // 브랜치 유동성 업데이트
        branches[branchId].totalLiquidity += msg.value;

        emit PositionOpened(msg.sender, branchId, msg.value, pos.entryPrice);
    }

    /**
     * @notice 브랜치 붕괴 및 유동성 재분배 (오라클 전용)
     * @param collapsingBranchId 붕괴할 브랜치 ID
     * @param survivingBranchIds 생존 브랜치 ID 배열
     */
    function collapseBranch(
        uint256 collapsingBranchId,
        uint256[] calldata survivingBranchIds
    ) external onlyOwner branchExists(collapsingBranchId) {
        Branch storage collapsingBranch = branches[collapsingBranchId];
        require(collapsingBranch.isActive, "Branch already collapsed");

        uint256 liquidityToRedistribute = collapsingBranch.totalLiquidity;
        uint256 survivorsCount = survivingBranchIds.length;
        require(survivorsCount > 0, "No surviving branches");

        // 브랜치 비활성화
        collapsingBranch.isActive = false;
        collapsingBranch.totalLiquidity = 0;

        // 유동성 재분배 (병렬 실행 가능)
        uint256 amountPerBranch = liquidityToRedistribute / survivorsCount;
        for (uint256 i = 0; i < survivorsCount; i++) {
            uint256 survivorId = survivingBranchIds[i];
            require(branches[survivorId].isActive, "Invalid survivor branch");
            branches[survivorId].totalLiquidity += amountPerBranch;
        }

        emit BranchCollapsed(
            collapsingBranchId,
            survivingBranchIds,
            liquidityToRedistribute
        );
    }

    // ========== 뷰 함수 ==========

    /**
     * @notice 현재 브랜치 가격 조회
     * @dev 실제 구현시 AMM 공식 적용
     */
    function getCurrentPrice(uint256 branchId) public view returns (uint256) {
        Branch storage branch = branches[branchId];
        if (branch.totalLiquidity == 0) return 10000; // 기본값

        // 간단한 가격 모델 (실제로는 AMM 곡선 사용)
        return (branch.probability * 10000) / 10000;
    }

    /**
     * @notice 활성 브랜치 목록 조회
     */
    function getActiveBranches() external view returns (uint256[] memory) {
        uint256 count = 0;

        // 먼저 개수 세기
        for (uint256 i = 1; i < nextBranchId; i++) {
            if (branches[i].isActive) count++;
        }

        // 배열 생성 및 채우기
        uint256[] memory activeBranchIds = new uint256[](count);
        uint256 index = 0;
        for (uint256 i = 1; i < nextBranchId; i++) {
            if (branches[i].isActive) {
                activeBranchIds[index++] = i;
            }
        }

        return activeBranchIds;
    }

    // ========== 관리자 함수 ==========

    /**
     * @notice 긴급 정지
     */
    function pause() external onlyOwner {
        _pause();
    }

    /**
     * @notice 정지 해제
     */
    function unpause() external onlyOwner {
        _unpause();
    }

    /**
     * @notice 수수료 인출
     */
    function withdrawFees() external onlyOwner {
        uint256 balance = address(this).balance;
        require(balance > 0, "No fees to withdraw");
        payable(owner()).transfer(balance);
    }

    // ========== 내부 함수 ==========

    /**
     * @notice 풀 컨트랙트 배포 (TODO: 실제 구현)
     */
    function deployPool(uint256 branchId) internal returns (address) {
        // CREATE2를 사용한 예측 가능한 주소 생성
        // bytes32 salt = keccak256(abi.encodePacked(branchId));
        // BranchPool pool = new BranchPool{salt: salt}(address(this), branchId);
        // return address(pool);
        return address(0); // 임시
    }
}
