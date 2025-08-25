import { createConfig, http } from "wagmi";
import { createClient } from "viem";
import { monadTestnet } from "./chain";
import { injected, walletConnect } from "wagmi/connectors";

export const config = createConfig({
  chains: [monadTestnet],
  connectors: [
    injected(),
    walletConnect({
      projectId: process.env.NEXT_PUBLIC_WALLETCONNECT_PROJECT_ID || "",
    }),
  ],
  client({ chain }) {
    return createClient({ chain, transport: http() });
  },
});
