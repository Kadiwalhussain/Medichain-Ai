/** @type {import('next').NextConfig} */
const nextConfig = {
  reactStrictMode: true,
  // Faster production builds + smaller client graphs for heavy UI kits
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
  webpack: (config) => {
    config.externals.push("pino-pretty", "lokijs", "encoding");

    // MetaMask SDK HeartbeatWorker is ESM and breaks Terser when treated as a worker
    config.module.rules.push({
      test: /HeartbeatWorker\.js$/,
      use: "null-loader",
    });

    // Ensure worker-like chunks aren't minified as classic scripts
    if (config.optimization?.minimizer) {
      for (const plugin of config.optimization.minimizer) {
        if (plugin?.options?.terserOptions) {
          plugin.options.exclude = /HeartbeatWorker|empty-module/;
        }
      }
    }

    return config;
  },
};

export default nextConfig;
