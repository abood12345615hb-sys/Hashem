import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
import path from 'path'
import fs from 'fs'

// إشعارات Android / iOS تُفعَّل فقط إن وُجد ملف إعداد Firebase للمنصة (وإلا تتعطل الإضافة عند التشغيل)
const fb = (f: string) => fs.existsSync(path.resolve(__dirname, 'branding/firebase', f))

// ─── النسخة التجريبية (فرع hostinger-trial) ───
// متغيرات مشروع Vercel تخص الموقع الفعلي وتتغلب على .env.production، فنتجاهلها هنا
if (process.env.VERCEL) for (const k of Object.keys(process.env)) if (k.startsWith('VITE_')) delete process.env[k]
// ويفشل البناء إن أشار إلى القاعدة الفعلية أو لم يشر إلى سيرفر التجربة
const trialGuard = {
  name: 'trial-guard',
  generateBundle(_: unknown, bundle: Record<string, { type: string; code?: string }>) {
    const code = Object.values(bundle).map((f) => (f.type === 'chunk' ? f.code ?? '' : '')).join('')
    if (code.includes('lezzbokwhctkfmlanibf') || !code.includes('srv2324906.hstgr.cloud')) throw new Error('trial build must point to the Hostinger server only')
  },
}

export default defineConfig({
  base: '/',
  plugins: [react(), trialGuard],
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
