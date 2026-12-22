import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  output: process.env.CHESSLAB_STANDALONE === "1" ? "standalone" : undefined,
  experimental: { goRoutes: true },
  turbopack: {
    rules: {
      "*.css": { loaders: ["@tailwindcss/turbopack"] },
    },
  },
};

export default nextConfig;
