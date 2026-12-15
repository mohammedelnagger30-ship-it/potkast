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
    exclude: [],
  },
  build: {
    target: 'es2018',
    esbuild: {
      drop: ['console', 'debugger'],
    },
    rollupOptions: {
      output: {
        // Keep the entry chunk focused on app code; the heavy vendors are
        // cached once and only loaded by the routes that actually use them.
        manualChunks(id) {
          if (!id.includes('node_modules')) return undefined;
          if (id.includes('recharts') || id.includes('d3-') || id.includes('victory-vendor')) return 'charts';
          if (id.includes('@supabase')) return 'supabase';
          if (id.includes('react-router')) return 'router';
          if (id.includes('@capacitor')) return 'capacitor';
          if (id.includes('lucide-react')) return 'icons';
          if (id.includes('/react/') || id.includes('/react-dom/') || id.includes('scheduler')) return 'react';
          return undefined;
        },
      },
    },
  },
});
