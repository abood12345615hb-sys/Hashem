/** يحوّل عنصر الفاتورة إلى PDF ويشاركه (واتساب وغيره)، أو ينزّله إن لم يدعم الجهاز المشاركة */
export async function sharePdf(elementId: string, name: string, a4: boolean) {
  const [{ default: html2canvas }, { jsPDF }] = await Promise.all([import('html2canvas'), import('jspdf')])
  const el = document.getElementById(elementId)!
  const canvas = await html2canvas(el, { scale: 2, useCORS: true, backgroundColor: '#fff' })
  const w = a4 ? 210 : 80
  const h = (canvas.height * w) / canvas.width
  const pdf = new jsPDF({ unit: 'mm', format: [w, h], orientation: h >= w ? 'p' : 'l' })
  pdf.addImage(canvas.toDataURL('image/jpeg', 0.92), 'JPEG', 0, 0, w, h)
  const file = new File([pdf.output('blob')], `${name}.pdf`, { type: 'application/pdf' })
  if (navigator.canShare?.({ files: [file] })) await navigator.share({ files: [file] })
  else pdf.save(file.name)
}
