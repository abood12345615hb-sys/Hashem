import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
import path from 'path'
import fs from 'fs'

// إشعارات Android / iOS تُفعَّل فقط إن وُجد ملف إعداد Firebase للمنصة (وإلا تتعطل الإضافة عند التشغيل)
const fb = (f: string) => fs.existsSync(path.resolve(__dirname, 'branding/firebase', f))

export default defineConfig({
  base: '/',
  plugins: [react()],
  define: {
    __APP_VERSION__: JSON.stringify(JSON.parse(fs.readFileSync(path.resolve(__dirname, 'package.json'), 'utf8')).version),
    __PUSH_ANDROID__: JSON.stringify(fb('google-services.json')),
    __PUSH_IOS__: JSON.stringify(fb('GoogleService-Info.plist')),
  },
  resolve: { alias: { '@': path.resolve(__dirname, 'src') } },
  server: { port: 5173, host: true },
  // نسخة الإنتاج: بدون خرائط مصدر، وبدون تعليقات التراخيص وأوامر debugger لتصغير الحجم
  esbuild: { drop: ['debugger'], legalComments: 'none' },
  build: { outDir: 'dist', target: 'es2020', sourcemap: false, minify: 'esbuild', cssMinify: true, reportCompressedSize: false, chunkSizeWarningLimit: 1200 },
})
