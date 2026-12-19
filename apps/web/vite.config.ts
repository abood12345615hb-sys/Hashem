import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
import path from 'path'

export default defineConfig({
  base: '/',
  plugins: [react()],
  resolve: { alias: { '@': path.resolve(__dirname, 'src') } },
  server: { port: 5173, host: true },
  // نسخة الإنتاج: بدون خرائط مصدر، وبدون تعليقات التراخيص وأوامر debugger لتصغير الحجم
  esbuild: { drop: ['debugger'], legalComments: 'none' },
  build: { outDir: 'dist', target: 'es2020', sourcemap: false, minify: 'esbuild', cssMinify: true, reportCompressedSize: false, chunkSizeWarningLimit: 1200 },
})
