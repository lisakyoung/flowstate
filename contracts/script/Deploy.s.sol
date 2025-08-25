// contracts/script/Deploy.s.sol
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Script.sol";
import "../src/BranchController.sol";

contract DeployScript is Script {
    function run() external {
        // 환경 변수에서 프라이빗 키 읽기
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");

        // 배포 시작
        vm.startBroadcast(deployerPrivateKey);

        // BranchController 배포
        BranchController controller = new BranchController();

        // 배포 종료
        vm.stopBroadcast();

        // 배포 정보 출력
        console.log("====================================");
        console.log("Deployment successful!");
        console.log("====================================");
        console.log("BranchController:", address(controller));
        console.log("Chain ID:", block.chainid);
        console.log("Deployer:", vm.addr(deployerPrivateKey));
        console.log("====================================");

        // 프론트엔드용 JSON 파일 생성
        string memory json = string(
            abi.encodePacked(
                '{"branchController":"',
                vm.toString(address(controller)),
                '","chainId":',
                vm.toString(block.chainid),
                ',"deployedAt":',
                vm.toString(block.timestamp),
                "}"
            )
        );

        vm.writeFile("./broadcast/latest.json", json);
    }
}
