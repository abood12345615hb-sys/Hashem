/**
 * طباعة عنصر واحد (إيصال أو ملصقات باركود أو فاتورة A4) كاملاً دون اقتصاص.
 * يُنسخ العنصر إلى جذر الصفحة خارج النوافذ المنبثقة (حدودها وتمريرها كانا يقصّان المحتوى، وبعض متصفحات
 * الهاتف تطبع الصفحة الأصلية حتى لو طُلبت طباعة إطار داخلي)، ثم يُخفى كل ما عداه أثناء الطباعة.
 *  - receipt: ورق 80mm بطول الإيصال بالضبط، وهامش داخلي 4.5mm لأن الطابعة الحرارية لا تطبع إلا ≈ 72mm من العرض.
 *  - labels: يتكيّف مع عرض الورق (عمودان على 80mm، وأكثر على A4).
 */
type PrintKind = 'receipt' | 'labels' | 'a4'
let cleanup: (() => void) | null = null

const PAGE: Record<PrintKind, string> = { receipt: '', labels: '@page{margin:4mm}', a4: '' }
const AREA: Record<PrintKind, string> = {
  receipt: 'width:80mm!important;padding:3mm 4.5mm 4mm!important',
  labels: 'width:100%!important;padding:0!important',
  a4: '',
}

export async function printArea(elementId: string, kind: PrintKind) {
  const src = document.getElementById(elementId)
  if (!src) return window.print()
  cleanup?.()

  const width = kind === 'receipt' ? '80mm' : kind === 'labels' ? '72mm' : '210mm'
  const root = document.createElement('div')
  root.id = 'print-root'
  root.setAttribute('aria-hidden', 'true')
  const clone = src.cloneNode(true) as HTMLElement
  clone.classList.remove('paper-out')
  root.appendChild(clone)

  const style = document.createElement('style')
  const area = AREA[kind]
  style.textContent = `
@media screen{#print-root{position:fixed;top:0;left:-9999px;width:${width};visibility:hidden;pointer-events:none}#print-root>#${elementId}{${area}}}
@media print{
  html,body{margin:0!important;padding:0!important;min-height:0!important}
  body>*:not(#print-root){display:none!important}
  #print-root{display:block!important;position:static!important;visibility:visible!important}
  #print-root *{visibility:visible!important}
  #print-root .no-print{display:none!important}
  #print-root>#${elementId}{position:static!important;max-width:none!important;margin:0!important;border:0!important;box-shadow:none!important;animation:none!important;overflow:visible!important;background-color:#fff!important;-webkit-print-color-adjust:exact;print-color-adjust:exact;${area}}
}
${PAGE[kind]}`
  document.head.appendChild(style)
  document.body.appendChild(root)

  // الإيصال ورق أبيض دائماً حتى لو كان النظام في الوضع الداكن
  const wasDark = document.documentElement.classList.contains('dark')
  document.documentElement.classList.remove('dark')

  await Promise.all([...root.querySelectorAll('img')].map((img) => (img.complete ? null : new Promise((r) => { img.onload = img.onerror = () => r(null) }))))
  try { await document.fonts?.ready } catch { /* */ }

  if (kind === 'receipt') {
    const heightMm = Math.ceil(clone.getBoundingClientRect().height / (96 / 25.4)) + 3
    style.textContent += `@page{size:80mm ${heightMm}mm;margin:0}`
  }

  cleanup = () => {
    root.remove(); style.remove()
    if (wasDark) document.documentElement.classList.add('dark')
    window.removeEventListener('pointerdown', later, true); window.removeEventListener('keydown', later, true)
    cleanup = null
  }
  // متصفحات الهاتف تجهّز المعاينة بعد عودة print()، فلا تُزال النسخة إلا عند أول تفاعل لاحق مع الصفحة
  const later = () => cleanup?.()
  window.print()
  setTimeout(() => { window.addEventListener('pointerdown', later, true); window.addEventListener('keydown', later, true) }, 800)
}
