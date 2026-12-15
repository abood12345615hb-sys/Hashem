/** توحيد النص العربي للبحث: يتجاهل التشكيل والهمزات والتاء المربوطة والياء/الألف المقصورة، ويحوّل الأرقام الهندية */
export const normText = (s: unknown) =>
  String(s ?? '').toLowerCase()
    .replace(/[\u064B-\u0652\u0640]/g, '')
    .replace(/[أإآٱ]/g, 'ا').replace(/ى/g, 'ي').replace(/ة/g, 'ه')
    .replace(/[٠-٩]/g, (d) => String('٠١٢٣٤٥٦٧٨٩'.indexOf(d)))
    .replace(/\s+/g, ' ').trim()

/** هل يطابق أي من الحقول كل كلمات نص البحث؟ (نص بحث فارغ = يطابق الكل) */
export function matchText(q: string | undefined, ...fields: unknown[]) {
  const n = normText(q)
  if (!n) return true
  const hay = fields.map(normText).join(' ')
  return n.split(' ').every((w) => hay.includes(w))
}
