// infra/scripts/update-frontend.js
const fs = require("fs");
const path = require("path");

// 배포 결과 읽기
const deploymentPath = path.join(
  __dirname,
  "../../contracts/broadcast/latest.json"
);
const deployment = JSON.parse(fs.readFileSync(deploymentPath, "utf8"));

// 환경 변수 파일 업데이트
const envPath = path.join(__dirname, "../../web/.env.local");
let envContent = fs.existsSync(envPath) ? fs.readFileSync(envPath, "utf8") : "";

// 컨트랙트 주소 업데이트
envContent = envContent.replace(
  /NEXT_PUBLIC_BRANCH_CONTROLLER_ADDRESS=.*/g,
  ""
);
envContent += `\nNEXT_PUBLIC_BRANCH_CONTROLLER_ADDRESS="${deployment.branchController}"`;

fs.writeFileSync(envPath, envContent.trim());

console.log("✅ Frontend 환경 변수 업데이트 완료");
console.log(`   BranchController: ${deployment.branchController}`);
