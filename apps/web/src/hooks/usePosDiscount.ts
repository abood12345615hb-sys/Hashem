import { useQuery } from '@tanstack/react-query'
import { supabase } from '@/lib/supabase'
import { usePermission } from '@/hooks/usePermission'

export type PosDiscountMode = 'off' | 'cap' | 'all'
export type PosDiscount = { enabled: boolean; percent: number; mode: PosDiscountMode; global_percent: number }
const KEY = 'pos.discount_percent'

/** سقف الخصم الذي حدده مدير النظام/الإدارة الرئيسية؛ يصل لكل الفروع والبوثات تلقائياً لأنه إعداد عام */
export function usePosDiscountSetting() {
  return useQuery({
    queryKey: ['settings', KEY],
    queryFn: async (): Promise<PosDiscount> => {
      const { data } = await supabase.from('settings').select('value').eq('key', KEY).is('branch_id', null).maybeSingle()
      const v = (data?.value ?? {}) as Partial<PosDiscount>
      const cached: PosDiscount = { enabled: !!v.enabled, percent: Number(v.percent ?? 10), mode: v.mode ?? 'cap', global_percent: Number(v.global_percent ?? 10) }
      try { localStorage.setItem('pos-discount', JSON.stringify(cached)) } catch { /* التخزين غير متاح */ }
      return cached
    },
    initialData: () => { try { return JSON.parse(localStorage.getItem('pos-discount') ?? 'null') ?? undefined } catch { return undefined } },
    initialDataUpdatedAt: 0,   // النسخة المخزنة للعمل دون اتصال فقط، ويُعاد الجلب فوراً
    staleTime: 60_000,
    refetchInterval: 5 * 60_000,
  })
}

/** الحد الأقصى المسموح للمستخدم الحالي: null = بلا سقف (مدير النظام/الإدارة الرئيسية)، 0 = لا خصم */
export function useMaxDiscountPct(): number | null {
  const { can } = usePermission()
  const { data } = usePosDiscountSetting()
  if (data?.mode === 'off' || data?.mode === 'all') return 0   // يسري على الجميع
  if (can('discounts', 'approve')) return null
  return data?.enabled ? data.percent : 0
}
