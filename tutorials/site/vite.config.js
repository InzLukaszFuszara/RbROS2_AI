import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

// The site reads the tutorials (README.md, Ruby scripts, YAML files and
// Cucumber features) straight from ../basic, ../intermediate and ../expert,
// so what the reader sees is exactly what the tests run.
export default defineConfig({
  base: './',
  plugins: [react()],
  server: { fs: { allow: ['..'] } },
  build: { chunkSizeWarningLimit: 1000 },
});
