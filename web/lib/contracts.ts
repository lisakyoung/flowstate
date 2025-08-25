// 이 파일은 배포 스크립트가 자동으로 업데이트합니다
export const BRANCH_CONTROLLER_ADDRESS =
  process.env.NEXT_PUBLIC_BRANCH_CONTROLLER_ADDRESS || "0x0";

export const BRANCH_CONTROLLER_ABI = [
  {
    inputs: [
      { internalType: "bytes32", name: "condition", type: "bytes32" },
      { internalType: "uint256", name: "initialProbability", type: "uint256" },
    ],
    name: "createBranch",
    outputs: [{ internalType: "uint256", name: "", type: "uint256" }],
    stateMutability: "payable",
    type: "function",
  },
  {
    inputs: [{ internalType: "uint256", name: "branchId", type: "uint256" }],
    name: "openPosition",
    outputs: [],
    stateMutability: "payable",
    type: "function",
  },
  {
    inputs: [],
    name: "getActiveBranches",
    outputs: [{ internalType: "uint256[]", name: "", type: "uint256[]" }],
    stateMutability: "view",
    type: "function",
  },
  {
    anonymous: false,
    inputs: [
      {
        indexed: true,
        internalType: "uint256",
        name: "branchId",
        type: "uint256",
      },
      {
        indexed: true,
        internalType: "address",
        name: "creator",
        type: "address",
      },
      {
        indexed: false,
        internalType: "bytes32",
        name: "condition",
        type: "bytes32",
      },
      {
        indexed: false,
        internalType: "uint256",
        name: "initialLiquidity",
        type: "uint256",
      },
    ],
    name: "BranchCreated",
    type: "event",
  },
] as const;
