import * as XLSX from 'xlsx'
import { t } from '@/lib/i18n'

/**
 * تصدير بيانات كملف Excel حقيقي (.xlsx) بدل CSV نصي.
 * السبب: CSV مبني يدوياً بفاصلة قد يعرضه إكسل في عمود واحد غير مرتب حسب إعدادات
 * الفاصل الإقليمي بجهاز المستخدم؛ ملف xlsx ثنائي حقيقي لا يعتمد على هذا الإعداد إطلاقاً.
 *
 * @param filename اسم الملف بدون امتداد
 * @param headers عناوين الأعمدة بالترتيب
 * @param rows كل صف كمصفوفة قيم بترتيب headers نفسه
 * @param sheetName اسم الورقة (اختياري)
 */
export function exportRowsToXlsx(filename: string, headers: string[], rows: (string | number | null | undefined)[][], sheetName = 'Sheet1') {
  const data = [headers.map((h) => t(h)), ...rows.map((r) => r.map((v) => (v == null ? '' : v)))]
  const ws = XLSX.utils.aoa_to_sheet(data)
  ws['!cols'] = headers.map((h, i) => ({ wch: Math.min(40, Math.max(10, h.length, ...rows.map((r) => String(r[i] ?? '').length))) }))
  const wb = XLSX.utils.book_new()
  XLSX.utils.book_append_sheet(wb, ws, sheetName)
  XLSX.writeFile(wb, `${filename}.xlsx`)
}

/** يبني صفوف xlsx من مصفوفة سجلات + أعمدة [key, header]، مع تطبيق الترجمة والتحويل الشائع. */
export function exportRecordsToXlsx(filename: string, records: Record<string, unknown>[], cols: [string, string][], extraRow?: (string | number)[]) {
  const headers = cols.map((c) => c[1])
  const rows = records.map((r) => cols.map((c) => {
    const v = r[c[0]]
    return typeof v === 'string' ? t(v) : (v as string | number | null | undefined)
  }))
  if (extraRow) rows.push(extraRow)
  exportRowsToXlsx(filename, headers, rows)
}
