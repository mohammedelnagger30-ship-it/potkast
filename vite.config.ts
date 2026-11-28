import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';
import { fileURLToPath, URL } from 'node:url';

// Unique per build, not just per commit: a Vercel "Redeploy" of the same commit
// must still produce a new sw.js so browsers detect the new deployment.
const webBuildId = `${process.env.VERCEL_GIT_COMMIT_SHA?.slice(0, 8) || 'local'}-${Date.now().toString(36)}`;

export default defineConfig({
  plugins: [
    react(),
    {
      name: 'stamp-service-worker',
      apply: 'build',
      closeBundle() {
        const swPath = resolve(process.cwd(), 'dist/sw.js');
        if (!existsSync(swPath)) return;
        const source = readFileSync(swPath, 'utf8');
        writeFileSync(swPath, source.replaceAll('__WEB_BUILD_ID__', webBuildId));
      },
    },
  ],
  resolve: {
    alias: {
      '@': fileURLToPath(new URL('./src', import.meta.url)),
    },
  },
  optimizeDeps: {
    exclude: ['lucide-react'],
  },
});
