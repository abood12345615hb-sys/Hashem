import { supabase } from './supabase'

let names: { at: number; map: Promise<Record<string, string>> } | null = null
const load = () => {
  if (!names || Date.now() - names.at > 10 * 60_000) {
    const map = (async () => {
      const { data, error } = await supabase.rpc('fn_user_names')
      if (error) { names = null; return {} }
      return Object.fromEntries(((data ?? []) as { id: string; full_name: string }[]).map((u) => [u.id, u.full_name]))
    })()
    names = { at: Date.now(), map }
  }
  return names.map
}

/**
 * جدول المستخدمين لا يقرؤه إلا من يملك صلاحية «المستخدمون»، فيرجع اسم الزميل المضمَّن فارغاً لغيره
 * (من فتح الوردية، من اعتمد الطلب، من صرف التحويل…). نكمل الناقص من دالة الأسماء الآمنة.
 * fields: اسم الحقل المضمَّن ← عمود المعرّف، مثل { creator: 'created_by' }
 */
export async function withNames<T extends Record<string, any>>(rows: T[], fields: Record<string, string>): Promise<T[]> {
  const missing = rows.some((r) => Object.entries(fields).some(([f, id]) => r[id] && !r[f]))
  if (!missing) return rows
  const map = await load()
  return rows.map((r) => {
    const add: Record<string, { full_name: string }> = {}
    for (const [f, id] of Object.entries(fields)) if (r[id] && !r[f] && map[r[id]]) add[f] = { full_name: map[r[id]] }
    return { ...r, ...add }
  })
}
