import { t } from '@/lib/i18n'

/**
 * تصدير بيانات كملف Excel حقيقي (.xlsx) بدل CSV نصي.
 * السبب: CSV مبني يدوياً بفاصلة قد يعرضه إكسل في عمود واحد غير مرتب حسب إعدادات
 * الفاصل الإقليمي بجهاز المستخدم؛ ملف xlsx ثنائي حقيقي لا يعتمد على هذا الإعداد إطلاقاً.
 *
 * Patch 36: استُبدلت مكتبة xlsx (SheetJS 0.18.5 — ثغرات Prototype Pollution و ReDoS ولا تحديث لها على npm)
 * بمكتبة write-excel-file التي تكتب فقط ولا تقرأ ملفات، وتُحمَّل عند الحاجة لتقليل حجم التطبيق.
 *
 * @param filename اسم الملف بدون امتداد
 * @param headers عناوين الأعمدة بالترتيب
 * @param rows كل صف كمصفوفة قيم بترتيب headers نفسه
 * @param sheetName اسم الورقة (اختياري)
 */
export async function exportRowsToXlsx(filename: string, headers: string[], rows: (string | number | null | undefined)[][], sheetName = 'Sheet1') {
  const { default: writeXlsxFile } = await import('write-excel-file/browser')
  const head = headers.map((h) => ({ value: t(h), fontWeight: 'bold' as const }))
  const body = rows.map((r) => r.map((v) => (v == null || v === '' ? null : v)))
  const columns = headers.map((h, i) => ({ width: Math.min(40, Math.max(10, h.length, ...rows.map((r) => String(r[i] ?? '').length))) }))
  // اسم الورقة في إكسل: 31 حرفاً كحد أقصى وبدون الرموز \ / ? * [ ] :
  const sheet = sheetName.replace(/[\\/?*[\]:]/g, ' ').slice(0, 31) || 'Sheet1'
  await writeXlsxFile([head, ...body], { columns, sheet, rightToLeft: document.documentElement.dir === 'rtl' }).toFile(`${filename}.xlsx`)
}

/** يبني صفوف xlsx من مصفوفة سجلات + أعمدة [key, header]، مع تطبيق الترجمة والتحويل الشائع. */
export function exportRecordsToXlsx(filename: string, records: Record<string, unknown>[], cols: [string, string][], extraRow?: (string | number)[]) {
  const headers = cols.map((c) => c[1])
  const rows = records.map((r) => cols.map((c) => {
    const v = r[c[0]]
    return typeof v === 'string' ? t(v) : (v as string | number | null | undefined)
  }))
  if (extraRow) rows.push(extraRow)
  return exportRowsToXlsx(filename, headers, rows)
}
