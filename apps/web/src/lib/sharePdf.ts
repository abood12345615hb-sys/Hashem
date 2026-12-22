import { isNative } from './platform'

/** تحميل مكتبتي الرسم مسبقاً عند فتح الفاتورة، حتى لا يستهلك تنزيلهما مهلة المشاركة على اتصال بطيء */
const loadLibs = () => Promise.all([import('html2canvas'), import('jspdf')])
export const preloadShare = () => { loadLibs().catch(() => undefined) }

/** يحوّل عنصر الفاتورة إلى ملف PDF عالي الدقة.
 *  الصورة تُرسم بأربعة أضعاف حجم الشاشة (≈ 380 نقطة/بوصة لإيصال 80mm) وتُضمَّن JPEG بجودة عالية: يدخل الملف كما هو،
 *  بينما PNG كان يُفكّ ويُعاد ضغطه داخل الصفحة فيستغرق ثوانيَ على الهاتف وتنتهي مهلة المشاركة. */
export async function buildPdf(elementId: string, name: string, a4: boolean): Promise<File> {
  try {
    return await render(elementId, name, a4, a4 ? 3 : 4)
  } catch (e) {
    console.warn('sharePdf: retry with lower scale', e)
    return render(elementId, name, a4, 2) // هاتف ضعيف الذاكرة
  }
}

async function render(elementId: string, name: string, a4: boolean, maxScale: number): Promise<File> {
  const [{ default: html2canvas }, { jsPDF }] = await loadLibs()
  const src = document.getElementById(elementId)!
  // نسخة خارج النافذة بعرض الورق وهوامش داخلية: لا يقصّها إطار النافذة ولا تلتصق الكتابة بحافة الورقة
  const host = document.createElement('div')
  host.style.cssText = `position:absolute;top:0;left:-9999px;width:${a4 ? src.offsetWidth + 'px' : '302px'};background:#fff`
  const el = src.cloneNode(true) as HTMLElement
  el.classList.remove('paper-out')
  el.style.maxWidth = 'none'; el.style.margin = '0'; el.style.border = '0'; el.style.boxShadow = 'none'; el.style.animation = 'none'
  if (!a4) { el.style.width = '100%'; el.style.padding = '12px 16px 14px' }
  el.querySelectorAll('.no-print').forEach((n) => n.remove())
  host.appendChild(el)
  document.body.appendChild(host)
  // html2canvas يقيس خط الأساس بصورة داخل السطر، و Tailwind يجعل الصور block فينزل النص فوق الخطوط الفاصلة
  const fix = document.createElement('style')
  fix.textContent = 'body>div[style*="visibility: hidden"]>img{display:inline!important}'
  document.head.appendChild(fix)
  // انتظار تحميل صور الترويسة (SVG) قبل الرسم
  await Promise.all([...el.querySelectorAll('img')].map((img) => (img.complete ? Promise.resolve() : new Promise((r) => { img.onload = img.onerror = () => r(null) }))))
  // حد أعلى لعدد البكسلات حتى لا تفشل الأجهزة ضعيفة الذاكرة (Safari: ≈ 16 مليون بكسل)
  const maxPx = 14_000_000
  const area = el.offsetWidth * el.offsetHeight
  const scale = Math.max(2, Math.min(maxScale, Math.sqrt(maxPx / Math.max(area, 1))))
  let canvas: HTMLCanvasElement
  try {
    canvas = await html2canvas(el, { scale, useCORS: true, backgroundColor: '#ffffff', logging: false, onclone: (d) => d.documentElement.classList.remove('dark') })
  } finally { host.remove(); fix.remove() }
  const w = a4 ? 210 : 80
  const h = (canvas.height * w) / canvas.width
  const pdf = new jsPDF({ unit: 'mm', format: [w, h], orientation: h >= w ? 'p' : 'l', compress: true })
  const img = canvas.toDataURL('image/jpeg', 0.95)
  canvas.width = canvas.height = 0 // تحرير الذاكرة فوراً (iOS)
  if (!img.startsWith('data:image/jpeg')) throw new Error('canvas export failed')
  pdf.addImage(img, 'JPEG', 0, 0, w, h)
  return new File([pdf.output('blob')], `${name}.pdf`, { type: 'application/pdf' })
}

/** shared: فُتحت نافذة المشاركة · cancelled: أغلقها المستخدم · downloaded: نُزّل الملف (الجهاز لا يدعم المشاركة)
 *  tap: الملف جاهز لكن المتصفح يشترط ضغطة جديدة (انتهت مهلة الضغطة الأولى) */
export type ShareResult = 'shared' | 'cancelled' | 'downloaded' | 'tap'

export async function shareFile(file: File): Promise<ShareResult> {
  if (isNative()) return shareNative(file)
  if (navigator.canShare?.({ files: [file] })) {
    try {
      await navigator.share({ files: [file] })
      return 'shared'
    } catch (e) {
      const n = (e as DOMException)?.name
      if (n === 'AbortError') return 'cancelled'
      if (n === 'NotAllowedError') return 'tap'
      // أي رفض آخر من النظام: يُنزَّل الملف بدل الفشل
    }
  }
  const url = URL.createObjectURL(file)
  const a = document.createElement('a')
  a.href = url; a.download = file.name
  document.body.appendChild(a); a.click(); a.remove()
  setTimeout(() => URL.revokeObjectURL(url), 60_000)
  return 'downloaded'
}

/** تطبيق الهاتف: WebView لا يدعم navigator.share ولا تنزيل blob، فيُحفظ الملف مؤقتاً ويُفتح بنافذة مشاركة النظام */
async function shareNative(file: File): Promise<ShareResult> {
  const [{ Filesystem, Directory }, { Share }] = await Promise.all([import('@capacitor/filesystem'), import('@capacitor/share')])
  const data = await new Promise<string>((resolve, reject) => {
    const r = new FileReader()
    r.onload = () => resolve(String(r.result).split(',')[1])
    r.onerror = () => reject(r.error)
    r.readAsDataURL(file)
  })
  const { uri } = await Filesystem.writeFile({ path: file.name, data, directory: Directory.Cache })
  try {
    await Share.share({ title: file.name, files: [uri], dialogTitle: file.name })
    return 'shared'
  } catch (e) {
    if (/cancel/i.test(String((e as Error)?.message))) return 'cancelled'
    throw e
  }
}
