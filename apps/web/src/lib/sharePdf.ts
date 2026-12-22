/** يحوّل عنصر الفاتورة إلى PDF عالي الدقة ويشاركه (واتساب وغيره)، أو ينزّله إن لم يدعم الجهاز المشاركة.
 *  الدقة: الصورة تُرسم بأربعة أضعاف حجم الشاشة (≈ 380 نقطة/بوصة لإيصال 80mm) وتُحفظ PNG بلا ضغط مُتلِف،
 *  فتبقى الحروف والشعار والباركود حادة عند التكبير أو الطباعة من الهاتف. */
export async function sharePdf(elementId: string, name: string, a4: boolean) {
  const [{ default: html2canvas }, { jsPDF }] = await Promise.all([import('html2canvas'), import('jspdf')])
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
  const scale = Math.max(2, Math.min(a4 ? 3 : 4, Math.sqrt(maxPx / Math.max(area, 1))))
  let canvas: HTMLCanvasElement
  try {
    canvas = await html2canvas(el, { scale, useCORS: true, backgroundColor: '#ffffff', logging: false, onclone: (d) => d.documentElement.classList.remove('dark') })
  } finally { host.remove(); fix.remove() }
  const w = a4 ? 210 : 80
  const h = (canvas.height * w) / canvas.width
  const pdf = new jsPDF({ unit: 'mm', format: [w, h], orientation: h >= w ? 'p' : 'l', compress: true })
  pdf.addImage(canvas.toDataURL('image/png'), 'PNG', 0, 0, w, h, undefined, 'FAST')
  const file = new File([pdf.output('blob')], `${name}.pdf`, { type: 'application/pdf' })
  if (navigator.canShare?.({ files: [file] })) await navigator.share({ files: [file] })
  else pdf.save(file.name)
}
