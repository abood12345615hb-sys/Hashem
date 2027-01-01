import { useQuery } from '@tanstack/react-query'
import { supabase } from '@/lib/supabase'
import { withCache } from '@/lib/offline'
import { fmtNum } from '@/lib/formatters'
import { t } from '@/lib/i18n'

/**
 * منتجات الوزن (كيلو، نص كيلو، جرام): الكمية تُحفظ بوحدة المنتج وتُعرض وتُدخل بالجرام.
 * الخريطة: معرّف المنتج ← كم جراماً في وحدته (كيلو = 1000). المنتج غير الموجود فيها يُعدّ بالحبة كالمعتاد.
 */
export type Weights = Record<string, number>
const EMPTY: Weights = {}
let latest: Weights = EMPTY
/** آخر خريطة محمّلة — للنصوص خارج مكوّنات React (التقارير) */
export const weightsNow = () => latest

export function useWeights(): Weights {
  const { data } = useQuery({
    queryKey: ['products', 'weights'],
    queryFn: () => withCache('product-weights', async () => {
      const { data, error } = await supabase.from('products').select('id,unit:units!inner(grams)').not('unit.grams', 'is', null).limit(5000)
      if (error) throw error
      return Object.fromEntries((data ?? []).map((p: any) => [p.id, Number(p.unit.grams)])) as Weights
    }),
    networkMode: 'always', staleTime: 60_000,
  })
  if (data) latest = data
  return data ?? EMPTY
}

export const toGrams = (qty: number | string | null | undefined, grams: number) => Math.round(Number(qty ?? 0) * grams * 10) / 10
/** الجرامات إلى وحدة المنتج بدقة قاعدة البيانات (3 خانات) */
export const fromGrams = (g: number, grams: number) => Math.round((g / grams) * 1000) / 1000

/** «500 جرام» لمنتجات الوزن، وإلا الرقم كما هو */
export const qtyText = (w: Weights, productId: string | null | undefined, qty: number | string | null | undefined) => {
  const g = productId ? w[productId] : undefined
  return g ? `${fmtNum(toGrams(qty, g))} ${t('جرام')}` : fmtNum(qty)
}

/** إجمالي كميات أصناف مختلفة: القطع معاً والوزن معاً («12 + 500 جرام») */
export const qtySum = (w: Weights, rows: { product_id?: string | null; qty: number | string }[]) => {
  let pieces = 0, grams = 0
  for (const r of rows) { const g = r.product_id ? w[r.product_id] : undefined; if (g) grams += toGrams(r.qty, g); else pieces += Number(r.qty) }
  const weight = `${fmtNum(grams)} ${t('جرام')}`
  return !grams ? fmtNum(pieces) : !pieces ? weight : `${fmtNum(pieces)} + ${weight}`
}
