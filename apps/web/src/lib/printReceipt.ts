/**
 * طباعة إيصال 80mm بدقة كاملة: يُنسخ الإيصال وحده إلى إطار مخفي بورق بعرض 80mm وبطول الإيصال بالضبط
 * (بلا هوامش ولا صفحات إضافية)، فتطبع الطابعة الحرارية أو «حفظ كـ PDF» نصاً وشعاراً متجهَين حادَّين.
 */
export async function printReceipt(elementId: string) {
  const src = document.getElementById(elementId)
  if (!src) return window.print()

  const PX_PER_MM = 96 / 25.4
  const frame = document.createElement('iframe')
  frame.setAttribute('aria-hidden', 'true')
  frame.style.cssText = 'position:fixed;inset-inline-end:0;bottom:0;width:80mm;height:10px;border:0;opacity:0;pointer-events:none'
  document.body.appendChild(frame)
  const doc = frame.contentDocument!
  const styles = [...document.querySelectorAll('link[rel="stylesheet"], style')].map((n) => n.outerHTML).join('')
  doc.open()
  doc.write(`<!doctype html><html lang="${document.documentElement.lang || 'ar'}" dir="${document.documentElement.dir || 'rtl'}"><head><meta charset="utf-8">${styles}
<style>html,body{margin:0;padding:0;background:#fff}
#print-area{width:80mm!important;max-width:none!important;margin:0!important;padding:2mm 3mm 4mm!important;border:0!important;box-shadow:none!important;animation:none!important;
-webkit-print-color-adjust:exact;print-color-adjust:exact;visibility:visible!important;position:static!important}
.no-print{display:none!important}</style></head><body></body></html>`)
  doc.close()
  const clone = src.cloneNode(true) as HTMLElement
  clone.classList.remove('paper-out')
  doc.body.appendChild(clone)

  // انتظار الخطوط والصور (الترويسة SVG) قبل القياس والطباعة
  await Promise.all([...doc.images].map((img) => (img.complete ? null : new Promise((r) => { img.onload = img.onerror = () => r(null) }))))
  try { await (doc as any).fonts?.ready } catch { /* */ }
  await new Promise((r) => setTimeout(r, 50))

  const heightMm = Math.ceil(clone.getBoundingClientRect().height / PX_PER_MM) + 2
  const page = doc.createElement('style')
  page.textContent = `@page{size:80mm ${heightMm}mm;margin:0}`
  doc.head.appendChild(page)

  const win = frame.contentWindow!
  const cleanup = () => setTimeout(() => frame.remove(), 500)
  win.addEventListener('afterprint', cleanup, { once: true })
  win.focus()
  win.print()
  // بعض المتصفحات لا ترسل afterprint
  setTimeout(cleanup, 60_000)
}
