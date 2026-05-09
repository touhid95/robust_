/** @type {import('next').NextConfig} */
const nextConfig = {
  // Skip ESLint errors during production build (warnings still shown)
  eslint: {
    ignoreDuringBuilds: true,
  },
  // Skip TypeScript type errors during build
  typescript: {
    ignoreBuildErrors: true,
  },
};

export default nextConfig;
