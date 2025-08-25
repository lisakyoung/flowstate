import { defineChain } from "viem";

export const monadTestnet = defineChain({
  id: parseInt(process.env.NEXT_PUBLIC_CHAIN_ID || "10143"),
  name: process.env.NEXT_PUBLIC_CHAIN_NAME || "Monad Testnet",
  nativeCurrency: {
    decimals: 18,
    name: "MON",
    symbol: "MON",
  },
  rpcUrls: {
    default: {
      http: [
        process.env.NEXT_PUBLIC_MONAD_RPC || "https://testnet-rpc.monad.xyz",
      ],
    },
    public: {
      http: [
        process.env.NEXT_PUBLIC_MONAD_RPC || "https://testnet-rpc.monad.xyz",
      ],
    },
  },
  blockExplorers: {
    default: {
      name: "Monad Explorer",
      url: "https://testnet.monadexplorer.com",
    },
  },
  testnet: true,
});
