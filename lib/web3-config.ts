import { ensureSsrPolyfills } from "@/lib/ssr-polyfill";
import { connectorsForWallets, getDefaultConfig } from "@rainbow-me/rainbowkit";
import {
  metaMaskWallet,
  rainbowWallet,
  injectedWallet,
} from "@rainbow-me/rainbowkit/wallets";
import { http, createConfig, type Config } from "wagmi";
import { cookieStorage, createStorage } from "wagmi";
import { polygonAmoy, sepolia } from "wagmi/chains";

ensureSsrPolyfills();

const projectId =
  process.env.NEXT_PUBLIC_WALLETCONNECT_PROJECT_ID ||
  "demo-medichain-project-id";

/** Fake / missing WC project IDs hang the UI with failed relay retries. */
const isRealWalletConnectProject =
  Boolean(projectId) &&
  projectId !== "demo-medichain-project-id" &&
  projectId.length > 20;

const chainEnv = process.env.NEXT_PUBLIC_CHAIN ?? "polygonAmoy";

export const targetChain =
  chainEnv === "sepolia" ? sepolia : polygonAmoy;

/**
 * Singleton wagmi config — avoids WalletConnect "Init() was called N times"
 * during Next.js HMR / multiple provider mounts.
 */
const globalForWagmi = globalThis as unknown as {
  __medichainWagmiConfig?: Config;
};

function createWagmiConfig(): Config {
  // Fast path for demos: injected wallets only (MetaMask) — no WalletConnect
  // relay, which otherwise stalls clicks for seconds on a fake project id.
  if (!isRealWalletConnectProject) {
    const connectors = connectorsForWallets(
      [
        {
          groupName: "Recommended",
          wallets: [injectedWallet, metaMaskWallet, rainbowWallet],
        },
      ],
      {
        appName: "MediChain AI",
        projectId: projectId || "medichain-local-demo",
      }
    );

    return createConfig({
      connectors,
      chains: [targetChain],
      transports: {
        [polygonAmoy.id]: http(),
        [sepolia.id]: http(),
      },
      ssr: true,
      multiInjectedProviderDiscovery: false,
      storage: createStorage({
        storage: cookieStorage,
      }),
    });
  }

  return getDefaultConfig({
    appName: "MediChain AI",
    projectId,
    chains: [targetChain],
    ssr: true,
    storage: createStorage({
      storage: cookieStorage,
    }),
  });
}

export const wagmiConfig: Config =
  globalForWagmi.__medichainWagmiConfig ??
  (globalForWagmi.__medichainWagmiConfig = createWagmiConfig());
