// يتأكد قبل البناء أن بصمات (sha256) السكربتات المضمّنة في index.html موجودة في سياسة CSP داخل vercel.json.
// إن عدّلت أي <script> مضمّن في index.html فسيفشل البناء هنا ويطبع البصمة الجديدة لتضعها في vercel.json
// (الملفان: vercel.json في جذر المشروع و apps/web/vercel.json) — بدل أن تظهر شاشة بيضاء بعد النشر.
import { readFileSync, existsSync } from 'node:fs'
import { createHash } from 'node:crypto'
import { fileURLToPath } from 'node:url'
import path from 'node:path'

const here = path.dirname(fileURLToPath(import.meta.url))
const web = path.join(here, '..')
// يُحسب على نهايات أسطر LF (كما يُنشر على Vercel) حتى لا يفشل البناء على ويندوز بسبب CRLF
const html = readFileSync(path.join(web, 'index.html'), 'utf8').replace(/\r\n/g, '\n')
const hashes = [...html.matchAll(/<script(?![^>]*\bsrc=)[^>]*>([\s\S]*?)<\/script>/g)]
  .map((m) => `'sha256-${createHash('sha256').update(m[1], 'utf8').digest('base64')}'`)

let failed = false
for (const file of [path.join(web, 'vercel.json'), path.join(web, '..', '..', 'vercel.json')]) {
  if (!existsSync(file)) continue
  const csp = JSON.parse(readFileSync(file, 'utf8')).headers?.flatMap((h) => h.headers)
    .find((h) => h.key.toLowerCase() === 'content-security-policy')?.value ?? ''
  const missing = hashes.filter((h) => !csp.includes(h))
  if (missing.length) {
    failed = true
    console.error(`✗ CSP في ${path.relative(process.cwd(), file)} لا يحتوي بصمات السكربتات المضمّنة الحالية:\n  ${missing.join('\n  ')}`)
  }
}
if (failed) { console.error('أضف البصمات أعلاه إلى script-src في vercel.json ثم أعد البناء.'); process.exit(1) }
console.log(`✓ CSP يطابق ${hashes.length} سكربت مضمّن في index.html`)
