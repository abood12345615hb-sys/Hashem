/** يحوّل الأرقام العربية (٠-٩ و۰-۹) إلى إنجليزية في كل نصوص الصفحة، حتى القادمة من المتصفح أو القاعدة */
const MAP: Record<string, string> = { '٠': '0', '١': '1', '٢': '2', '٣': '3', '٤': '4', '٥': '5', '٦': '6', '٧': '7', '٨': '8', '٩': '9', '۰': '0', '۱': '1', '۲': '2', '۳': '3', '۴': '4', '۵': '5', '۶': '6', '۷': '7', '۸': '8', '۹': '9', '٫': '.', '٬': ',' }
const HAS = /[٠-٩۰-۹٫٬]/
const ALL = /[٠-٩۰-۹٫٬]/g
export const toLatinDigits = (s: string) => s.replace(ALL, (c) => MAP[c] ?? c)

function fix(node: Node) {
  if (node.nodeType === Node.TEXT_NODE) {
    const t = node.nodeValue
    if (t && HAS.test(t)) node.nodeValue = toLatinDigits(t)
    return
  }
  if (node.nodeType !== Node.ELEMENT_NODE) return
  const el = node as HTMLElement
  if (el.tagName === 'SCRIPT' || el.tagName === 'STYLE') return
  if (el instanceof HTMLInputElement || el instanceof HTMLTextAreaElement) {
    if (HAS.test(el.value)) el.value = toLatinDigits(el.value)
  }
  el.childNodes.forEach(fix)
}

export function startDigitNormalizer() {
  if (typeof document === 'undefined') return
  fix(document.body)
  new MutationObserver((muts) => {
    for (const m of muts) {
      if (m.type === 'characterData') fix(m.target)
      else m.addedNodes.forEach(fix)
    }
  }).observe(document.body, { childList: true, subtree: true, characterData: true })
  // الإدخال اليدوي بلوحة مفاتيح عربية
  document.addEventListener('input', (e) => {
    const el = e.target as HTMLInputElement | HTMLTextAreaElement
    if (el && typeof el.value === 'string' && HAS.test(el.value)) {
      const pos = el.selectionStart
      el.value = toLatinDigits(el.value)
      try { if (pos != null) el.setSelectionRange(pos, pos) } catch { /* بعض الحقول لا تدعم المؤشر */ }
    }
  }, true)
}
