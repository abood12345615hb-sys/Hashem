import { supabase } from '@/lib/supabase'

export interface EmployeeName { id: string; full_name: string; branch_id: string; branch_name: string | null; active: boolean }

/** أسماء موظفي مواقع المستخدم فقط (بلا راتب ولا هاتف) — تعمل لمن يملك القسم دون صلاحية «الموظفون» */
export async function employeeNames() {
  const { data, error } = await supabase.rpc('fn_employee_names')
  if (error) throw error
  return (data ?? []) as EmployeeName[]
}

const KEYS = { employee: 'employee_id', seller: 'sold_by', person: 'responsible_employee_id', beneficiary: 'beneficiary_employee_id' }

/** يملأ أسماء الموظفين التي يحجبها غياب صلاحية «الموظفون» بدل ظهورها فارغة */
export async function withEmployees<T>(rows: T[]): Promise<T[]> {
  const all = rows.flatMap((r: any) => (r?.invoice ? [r, r.invoice] : [r]))
  const missing = all.flatMap((r) => Object.entries(KEYS).filter(([k, id]) => r[id] && r[k] === null).map(([k, id]) => ({ r, k, id: r[id] as string })))
  if (!missing.length) return rows
  const names = new Map((await employeeNames()).map((e) => [e.id, e.full_name]))
  for (const m of missing) if (names.has(m.id)) m.r[m.k] = { full_name: names.get(m.id) }
  return rows
}
