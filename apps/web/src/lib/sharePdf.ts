/** يحوّل عنصر الفاتورة إلى PDF عالي الدقة ويشاركه (واتساب وغيره)، أو ينزّله إن لم يدعم الجهاز المشاركة.
 *  الدقة: الصورة تُرسم بأربعة أضعاف حجم الشاشة (≈ 380 نقطة/بوصة لإيصال 80mm) وتُحفظ PNG بلا ضغط مُتلِف،
 *  فتبقى الحروف والشعار والباركود حادة عند التكبير أو الطباعة من الهاتف. */
export async function sharePdf(elementId: string, name: string, a4: boolean) {
  const [{ default: html2canvas }, { jsPDF }] = await Promise.all([import('html2canvas'), import('jspdf')])
  const el = document.getElementById(elementId)!
  // انتظار تحميل صور الترويسة (SVG) قبل الرسم
  await Promise.all([...el.querySelectorAll('img')].map((img) => (img.complete ? Promise.resolve() : new Promise((r) => { img.onload = img.onerror = () => r(null) }))))
  // حد أعلى لعدد البكسلات حتى لا تفشل الأجهزة ضعيفة الذاكرة (Safari: ≈ 16 مليون بكسل)
  const maxPx = 14_000_000
  const area = el.offsetWidth * el.offsetHeight
  const scale = Math.max(2, Math.min(a4 ? 3 : 4, Math.sqrt(maxPx / Math.max(area, 1))))
  const canvas = await html2canvas(el, { scale, useCORS: true, backgroundColor: '#ffffff', logging: false })
  const w = a4 ? 210 : 80
  const h = (canvas.height * w) / canvas.width
  const pdf = new jsPDF({ unit: 'mm', format: [w, h], orientation: h >= w ? 'p' : 'l', compress: true })
  pdf.addImage(canvas.toDataURL('image/png'), 'PNG', 0, 0, w, h, undefined, 'FAST')
  const file = new File([pdf.output('blob')], `${name}.pdf`, { type: 'application/pdf' })
  if (navigator.canShare?.({ files: [file] })) await navigator.share({ files: [file] })
  else pdf.save(file.name)
}
