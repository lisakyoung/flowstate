// contracts/test/BranchController.t.sol
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../src/BranchController.sol";

contract BranchControllerTest is Test {
    BranchController public controller;
    address public alice = address(0x1);
    address public bob = address(0x2);

    // 테스트 설정
    function setUp() public {
        controller = new BranchController();

        // 테스트 계정에 자금 제공
        vm.deal(alice, 10 ether);
        vm.deal(bob, 10 ether);
    }

    // 브랜치 생성 테스트
    function testCreateBranch() public {
        vm.startPrank(alice);

        bytes32 condition = keccak256("ETH > 3000");
        uint256 probability = 5000; // 50%
        uint256 payment = 0.2 ether;

        // 브랜치 생성
        uint256 branchId = controller.createBranch{value: payment}(
            condition,
            probability
        );

        // 검증
        assertEq(branchId, 1);

        (
            uint256 id,
            bytes32 storedCondition,
            uint256 storedProbability,
            ,
            uint256 liquidity,
            bool isActive,
            ,
            address creator
        ) = controller.branches(branchId);

        assertEq(id, branchId);
        assertEq(storedCondition, condition);
        assertEq(storedProbability, probability);
        assertEq(liquidity, payment - 0.01 ether); // 수수료 제외
        assertTrue(isActive);
        assertEq(creator, alice);

        vm.stopPrank();
    }

    // 포지션 오픈 테스트
    function testOpenPosition() public {
        // 먼저 브랜치 생성
        vm.prank(alice);
        uint256 branchId = controller.createBranch{value: 0.2 ether}(
            keccak256("ETH > 3000"),
            5000
        );

        // Bob이 포지션 오픈
        vm.startPrank(bob);
        controller.openPosition{value: 1 ether}(branchId);

        // 포지션 확인
        (
            uint256 posBranchId,
            uint256 amount,
            uint256 entryPrice,
            uint256 timestamp
        ) = controller.positions(bob, branchId);

        assertEq(posBranchId, branchId);
        assertEq(amount, 1 ether);
        assertGt(entryPrice, 0);
        assertEq(timestamp, block.timestamp);

        vm.stopPrank();
    }

    // 브랜치 붕괴 테스트
    function testCollapseBranch() public {
        // 3개 브랜치 생성
        vm.startPrank(alice);
        uint256 branch1 = controller.createBranch{value: 0.5 ether}(
            keccak256("ETH > 2900"),
            3000
        );
        uint256 branch2 = controller.createBranch{value: 0.5 ether}(
            keccak256("ETH > 3000"),
            4000
        );
        uint256 branch3 = controller.createBranch{value: 0.5 ether}(
            keccak256("ETH > 3100"),
            3000
        );
        vm.stopPrank();

        // 브랜치 1을 붕괴시키고 유동성을 2,3으로 재분배
        uint256[] memory survivors = new uint256[](2);
        survivors[0] = branch2;
        survivors[1] = branch3;

        controller.collapseBranch(branch1, survivors);

        // 검증
        (, , , , , bool isActive1, , ) = controller.branches(branch1);
        (, , , , uint256 liquidity2, , , ) = controller.branches(branch2);
        (, , , , uint256 liquidity3, , , ) = controller.branches(branch3);

        assertFalse(isActive1); // branch1 비활성화
        assertGt(liquidity2, 0.5 ether); // 유동성 증가
        assertGt(liquidity3, 0.5 ether); // 유동성 증가
    }

    // 가스 리포트용 벤치마크
    function testGasCreateBranch() public {
        vm.prank(alice);
        controller.createBranch{value: 0.2 ether}(keccak256("benchmark"), 5000);
    }

    // 퍼즈 테스트: 랜덤 입력값 테스트
    function testFuzzCreateBranch(
        bytes32 condition,
        uint256 probability,
        uint256 payment
    ) public {
        // 입력값 제한
        probability = bound(probability, 1, 10000);
        payment = bound(payment, 0.11 ether, 10 ether);

        vm.prank(alice);
        uint256 branchId = controller.createBranch{value: payment}(
            condition,
            probability
        );

        assertTrue(branchId > 0);
    }
}
