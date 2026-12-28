import { useQuery } from '@tanstack/react-query'
import { supabase } from '@/lib/supabase'

/** طريقة احتساب الضريبة (يحددها مدير النظام): true = الأسعار شاملة الضريبة، false = تُضاف فوق السعر.
 *  تُحفظ محلياً لتعمل نقطة البيع دون اتصال بنفس طريقة الخادم. */
const KEY = 'hashim.tax_inclusive'
const cached = (): boolean => { try { return localStorage.getItem(KEY) !== '0' } catch { return true } }

export function useTaxInclusive(): boolean {
  const { data } = useQuery({
    queryKey: ['tax-inclusive'],
    queryFn: async () => {
      const { data, error } = await supabase.rpc('internal_prices_include_tax')
      if (error) throw error
      const v = data !== false
      try { localStorage.setItem(KEY, v ? '1' : '0') } catch { /* ignore */ }
      return v
    },
    staleTime: 60_000,
    initialData: cached,
    initialDataUpdatedAt: 0,
  })
  return data ?? true
}

/** أنواع الدفع الخاضعة للضريبة في نقطة البيع: الشبكة دائماً، والنقد والتحويل حسب إعداد مدير النظام (tax.pos_payments).
 *  تُحفظ محلياً للعمل دون اتصال. الخادم يرفض البيع إن اختلف الإعداد عمّا حُسب به (TAX_RULE_CHANGED). */
/** credit: ضريبة المتبقي الآجل تُضاف عند تحصيله من العميل (مفعّلة ما لم يوقفها مدير النظام) */
export interface PosTaxSetting { cash: boolean; transfer: boolean; credit: boolean }
const PKEY = 'hashim.pos_tax'
const pcached = (): PosTaxSetting => { const d = { cash: false, transfer: false, credit: true }; try { return { ...d, ...JSON.parse(localStorage.getItem(PKEY) ?? '{}') } } catch { return d } }

export function usePosTaxTypes(): string[] {
  const { data } = useQuery({
    queryKey: ['pos-tax-types'],
    queryFn: async () => {
      const { data, error } = await supabase.from('settings').select('value').eq('key', 'tax.pos_payments').is('branch_id', null).maybeSingle()
      if (error) throw error
      const v: PosTaxSetting = { cash: !!data?.value?.cash, transfer: !!data?.value?.transfer, credit: data?.value?.credit !== false }
      try { localStorage.setItem(PKEY, JSON.stringify(v)) } catch { /* ignore */ }
      return v
    },
    staleTime: 60_000, refetchInterval: 5 * 60_000,
    initialData: pcached, initialDataUpdatedAt: 0,
  })
  return ['bank', ...(data?.cash ? ['cash'] : []), ...(data?.transfer ? ['transfer'] : []), ...(data?.credit !== false ? ['credit'] : [])]
}
