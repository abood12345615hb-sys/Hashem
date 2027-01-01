// تقليص مجلد البناء قبل تغليفه في APK / EXE: حذف خطوط woff القديمة (woff2 كافٍ لـ WebView و Chromium) وخرائط المصدر
// الاستخدام: node scripts/slim-dist.mjs [مسار dist]
import fs from 'node:fs'
import path from 'node:path'

const dist = path.resolve(process.argv[2] || 'apps/web/dist')
if (!fs.existsSync(dist)) { console.log('• لا يوجد dist:', dist); process.exit(0) }
let removed = 0, bytes = 0
const walk = (d) => {
  for (const e of fs.readdirSync(d, { withFileTypes: true })) {
    const p = path.join(d, e.name)
    if (e.isDirectory()) { walk(p); continue }
    if (/\.(woff|map)$/i.test(e.name)) { bytes += fs.statSync(p).size; fs.unlinkSync(p); removed++ }
  }
}
walk(dist)
console.log(`✓ تقليص dist: حُذف ${removed} ملف (${(bytes / 1048576).toFixed(2)} MB)`)

// حماية: لا تُغلَّف نسخة لا تتصل بالخادم المحدد في apps/web/.env.production (أو VITE_SUPABASE_URL)
const env = fs.readFileSync(new URL('../apps/web/.env.production', import.meta.url), 'utf8')
const url = (process.env.VITE_SUPABASE_URL || /^VITE_SUPABASE_URL=(.*)$/m.exec(env)?.[1] || '').trim()
const js = fs.readdirSync(path.join(dist, 'assets')).filter((f) => f.endsWith('.js'))
if (!/^https:\/\//.test(url) || !js.some((f) => fs.readFileSync(path.join(dist, 'assets', f), 'utf8').includes(url))) {
  console.error(`✗ البناء لا يحتوي عنوان الخادم ${url || '(غير محدد)'} — تأكد من apps/web/.env.production`)
  process.exit(1)
}
console.log(`✓ البناء مربوط بالخادم ${url}`)
