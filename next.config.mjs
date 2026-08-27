import path from "path";
import { fileURLToPath } from "url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));

/** @type {import('next').NextConfig} */
const nextConfig = {
  reactStrictMode: true,
  experimental: {
    optimizePackageImports: [
      "lucide-react",
      "framer-motion",
      "recharts",
      "@radix-ui/react-avatar",
      "@radix-ui/react-checkbox",
      "@radix-ui/react-dialog",
      "@radix-ui/react-dropdown-menu",
      "@radix-ui/react-label",
      "@radix-ui/react-scroll-area",
      "@radix-ui/react-select",
      "@radix-ui/react-separator",
      "@radix-ui/react-slot",
      "@radix-ui/react-tabs",
      "date-fns",
    ],
  },
  // Transpile wallet SDKs that ship modern ESM exports
  transpilePackages: [
    "@x402/evm",
    "@x402/core",
    "@x402/svm",
    "@coinbase/cdp-sdk",
    "@base-org/account",
  ],
  webpack: (config) => {
    config.externals.push("pino-pretty", "lokijs", "encoding");

    // MetaMask SDK HeartbeatWorker is ESM and breaks Terser when treated as a worker
    config.module.rules.push({
      test: /HeartbeatWorker\.js$/,
      use: "null-loader",
    });

    if (config.optimization?.minimizer) {
      for (const plugin of config.optimization.minimizer) {
        if (plugin?.options?.terserOptions) {
          plugin.options.exclude = /HeartbeatWorker|empty-module/;
        }
      }
    }

    // Prefer fully specified resolution for package exports
    config.resolve = config.resolve || {};
    config.resolve.extensionAlias = {
      ...(config.resolve.extensionAlias || {}),
      ".js": [".js", ".ts", ".tsx"],
    };

    // MetaMask SDK optionally imports RN async-storage; stub it for web
    config.resolve.alias = {
      ...(config.resolve.alias || {}),
      "@react-native-async-storage/async-storage": path.resolve(
        __dirname,
        "lib/empty-module.js"
      ),
    };

    return config;
  },
};

export default nextConfig;
