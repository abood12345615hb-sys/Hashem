// توقيع ملفات Windows رقمياً (البرنامج، أداة الإزالة، والمثبّت) أثناء البناء.
//
// لماذا؟ Windows Defender و SmartScreen وبرامج الحماية تحكم على الملف غير الموقّع كمجهول المصدر،
// فتحذّر منه أو تحذفه. الحل الدائم الوحيد هو توقيعه بشهادة توقيع شيفرة (Code Signing) من جهة موثوقة.
//
// يعمل هذا الملف مع خدمة SSL.com eSigner (متاحة عالمياً وتعمل من GitHub Actions بلا جهاز USB).
// إن لم تُضبط متغيرات الشهادة، يمر البناء بلا توقيع كما كان (ويظهر تنبيه في سجل البناء).
//
// المتغيرات (تُضاف في GitHub → Settings → Secrets and variables → Actions):
//   ES_USERNAME        اسم مستخدم حساب SSL.com
//   ES_PASSWORD        كلمة مروره
//   ES_CREDENTIAL_ID   معرّف شهادة التوقيع في eSigner
//   ES_TOTP_SECRET     السر الخاص بالتحقق بخطوتين (من إعدادات eSigner)
//   CODESIGNTOOL_DIR   مجلد أداة CodeSignTool (يجهّزه سير العمل تلقائياً عند وجود ES_USERNAME)
const { execFileSync } = require('node:child_process')
const path = require('node:path')
const fs = require('node:fs')

let warned = false

exports.default = async function sign(configuration) {
  const file = configuration.path
  const { ES_USERNAME, ES_PASSWORD, ES_CREDENTIAL_ID, ES_TOTP_SECRET, CODESIGNTOOL_DIR } = process.env
  if (!ES_USERNAME || !ES_PASSWORD || !ES_CREDENTIAL_ID || !ES_TOTP_SECRET || !CODESIGNTOOL_DIR) {
    if (!warned) {
      warned = true
      console.log('  • التوقيع الرقمي: لا توجد شهادة (ES_* غير مضبوطة) — الملفات غير موقّعة وقد تحذّر منها برامج الحماية')
    }
    return
  }

  const tool = path.join(CODESIGNTOOL_DIR, process.platform === 'win32' ? 'CodeSignTool.bat' : 'CodeSignTool.sh')
  if (!fs.existsSync(tool)) throw new Error(`CodeSignTool غير موجود في ${CODESIGNTOOL_DIR}`)

  console.log(`  • توقيع ${path.basename(file)}`)
  // يُكتب الملف الموقّع في مجلد مؤقت ثم يحل محل الأصل (بدون أسئلة تفاعلية من الأداة)
  const out = fs.mkdtempSync(path.join(require('node:os').tmpdir(), 'hashim-sign-'))
  const win = process.platform === 'win32'
  // ملفات .bat تحتاج cmd، فتُحاط القيم بعلامات تنصيص حتى لا تُفسَّر رموز كلمة المرور (& | ^ مسافة)
  const q = (v) => (win ? `"${String(v).replace(/"/g, '""')}"` : String(v))
  const args = [
    'sign',
    q(`-username=${ES_USERNAME}`),
    q(`-password=${ES_PASSWORD}`),
    q(`-credential_id=${ES_CREDENTIAL_ID}`),
    q(`-totp_secret=${ES_TOTP_SECRET}`),
    q(`-input_file_path=${file}`),
    q(`-output_dir_path=${out}`),
  ]
  execFileSync(win ? q(tool) : tool, args, { cwd: CODESIGNTOOL_DIR, stdio: ['ignore', 'inherit', 'inherit'], shell: win, windowsVerbatimArguments: win })
  const signed = path.join(out, path.basename(file))
  if (!fs.existsSync(signed)) throw new Error(`فشل التوقيع: لم يُنتج ${path.basename(file)}`)
  fs.copyFileSync(signed, file)
  fs.rmSync(out, { recursive: true, force: true })
}
