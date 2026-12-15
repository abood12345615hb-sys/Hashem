// مزامنة الترجمة الإنجليزية تلقائياً:
//   node scripts/i18n-sync.mjs            ← فحص فقط: يعرض النصوص العربية الجديدة التي لا ترجمة لها
//   node scripts/i18n-sync.mjs --fix      ← يترجم الناقص عبر Claude API ويضيفه إلى src/i18n/en.json
//   node scripts/i18n-sync.mjs --fix --soft  ← كالسابق لكن لا يُفشل البناء أبداً (يُستخدم تلقائياً قبل build)
// المفتاح: متغير البيئة ANTHROPIC_API_KEY (محلياً أو Secret في GitHub/Vercel) — لا يُكتب في الكود ولا في المحادثة.
import fs from 'node:fs'
import path from 'node:path'
import { createRequire } from 'node:module'
import { fileURLToPath } from 'node:url'

const here = path.dirname(fileURLToPath(import.meta.url))
const web = path.resolve(here, '..')
const SRC = path.join(web, 'src')
const DICT = path.join(SRC, 'i18n/en.json')
const args = new Set(process.argv.slice(2))
const FIX = args.has('--fix'), SOFT = args.has('--soft')
const require = createRequire(path.join(web, 'package.json'))
let ts
try { ts = require('typescript') } catch { console.log('• i18n: typescript غير مثبّت — تخطّي'); process.exit(0) }

const AR = /[؀-ۿ]/
const SKIP_FILES = /(^|\/)(i18n\/|lib\/i18n\.ts|lib\/digits\.ts|lib\/search\.ts|components\/shared\/LangToggle\.tsx)/
const norm = (s) => s.replace(/\s+/g, ' ').trim()
const useful = (s) => AR.test(s) && !/^[\s٠-٩۰-۹٫٬.,:()\-–—/\\]*$/.test(s) && (s.match(/[ء-ي]/g) || []).length >= 2

// ───── 1) استخراج النصوص العربية من الشيفرة (AST دقيق بدل regex) ─────
const keys = new Map(), pats = new Map()
const add = (m, s, f) => { const k = norm(s); if (useful(k) && !m.has(k)) m.set(k, f) }
function files(d, out = []) {
  for (const e of fs.readdirSync(d, { withFileTypes: true })) {
    const p = path.join(d, e.name)
    if (e.isDirectory()) files(p, out); else if (/\.tsx?$/.test(e.name) && !/\.d\.ts$/.test(e.name)) out.push(p)
  }
  return out
}
for (const f of files(SRC)) {
  const rel = path.relative(SRC, f).replaceAll('\\', '/')
  if (SKIP_FILES.test(rel)) continue
  const sf = ts.createSourceFile(f, fs.readFileSync(f, 'utf8'), ts.ScriptTarget.ES2020, true, f.endsWith('x') ? ts.ScriptKind.TSX : ts.ScriptKind.TS)
  const visit = (n) => {
    if (ts.isImportDeclaration(n) || ts.isTypeNode(n) && !ts.isLiteralTypeNode(n)) return
    if (ts.isStringLiteral(n) || ts.isNoSubstitutionTemplateLiteral(n)) add(keys, n.text, rel)
    else if (ts.isTemplateExpression(n)) {
      let out = n.head.text; n.templateSpans.forEach((sp, i) => { out += `{${i}}` + sp.literal.text })
      if (AR.test(out.replace(/\{\d+\}/g, ''))) add(pats, out, rel)
    } else if (ts.isJsxText(n)) add(keys, n.text, rel)
    ts.forEachChild(n, visit)
  }
  visit(sf)
}

// ───── 2) تحميل منطق الترجمة الفعلي (lib/i18n.ts) لاختبار التغطية بدقة ─────
global.localStorage = { getItem: () => 'en', setItem() {} }
const code = ts.transpileModule(fs.readFileSync(path.join(SRC, 'lib/i18n.ts'), 'utf8'), { compilerOptions: { module: 'commonjs', target: 'es2020' } }).outputText
const mod = { exports: {} }; new Function('module', 'exports', 'require', code)(mod, mod.exports, require)
const dict = JSON.parse(fs.readFileSync(DICT, 'utf8'))
mod.exports.__test.load(dict)
const missK = [...keys.keys()].filter((k) => AR.test(mod.exports.t(k)))
const missP = [...pats.keys()].filter((k) => AR.test(mod.exports.t(k.replace(/\{\d+\}/g, '5'))))
const all = [...missK.map((k) => ({ k, kind: 'keys' })), ...missP.map((k) => ({ k, kind: 'patterns' }))]

if (!all.length) { console.log(`✓ i18n: كل النصوص مترجمة (${keys.size} نص، ${pats.size} قالب)`); process.exit(0) }
console.log(`! i18n: ${all.length} نص بلا ترجمة إنجليزية:`)
for (const { k } of all.slice(0, 40)) console.log('   -', k.slice(0, 90))
if (all.length > 40) console.log(`   … و${all.length - 40} أخرى`)
if (!FIX) { console.log('شغّل: npm run i18n   (يحتاج ANTHROPIC_API_KEY) لترجمتها تلقائياً'); process.exit(args.has('--strict') ? 1 : 0) }

// ───── 3) ترجمة الناقص تلقائياً ─────
const KEY = process.env.ANTHROPIC_API_KEY
if (!KEY) { console.log('• ANTHROPIC_API_KEY غير موجود — لم تُترجم النصوص (ستظهر بالعربية في الواجهة الإنجليزية حتى تُضاف)'); process.exit(SOFT ? 0 : 1) }
const MODEL = process.env.HASHIM_I18N_MODEL || 'claude-sonnet-5-5'
const SYSTEM = 'You translate Arabic UI strings of an ERP for a perfumes and incense retail brand (Hashim) into concise, natural English. Keep placeholders like {0} {1} exactly, keep punctuation, leading/trailing symbols and quotes («» → "" ), keep brand names. Return ONLY a JSON object mapping each input string to its English translation, no commentary.'
async function translate(batch) {
  const res = await fetch('https://api.anthropic.com/v1/messages', {
    method: 'POST', headers: { 'content-type': 'application/json', 'x-api-key': KEY, 'anthropic-version': '2023-06-01' },
    body: JSON.stringify({ model: MODEL, max_tokens: 8000, system: SYSTEM, messages: [{ role: 'user', content: JSON.stringify(batch) }] }),
  })
  if (!res.ok) throw new Error(`API ${res.status}: ${(await res.text()).slice(0, 200)}`)
  const txt = (await res.json()).content.map((b) => b.text ?? '').join('')
  return JSON.parse(txt.replace(/^```(?:json)?|```$/gm, '').trim())
}
const ph = (s) => (s.match(/\{\d+\}/g) || []).sort().join(',')
let added = 0
try {
  for (let i = 0; i < all.length; i += 60) {
    const slice = all.slice(i, i + 60)
    const out = await translate(slice.map((x) => x.k))
    for (const { k, kind } of slice) {
      const v = typeof out[k] === 'string' ? out[k].trim() : ''
      if (!v || AR.test(v) || ph(v) !== ph(k)) { console.log('  ✗ تُجوهل (ناتج غير صالح):', k.slice(0, 60)); continue }
      dict[kind][k] = v; added++
    }
  }
} catch (e) { console.log('! تعذّرت الترجمة التلقائية:', e.message); if (!SOFT) process.exit(1) }
if (added) { fs.writeFileSync(DICT, JSON.stringify(dict)); console.log(`✓ i18n: أُضيفت ${added} ترجمة إلى src/i18n/en.json`) }
