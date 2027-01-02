import type { InputHTMLAttributes } from 'react'
import clsx from 'clsx'
import { Input } from '@/components/ui/Field'
import { fromGrams, qtyText, toGrams, useWeights } from '@/hooks/useWeights'

/** كمية منتج: «500 جرام» لمنتجات الوزن، وإلا الرقم */
export function Qty({ id, v }: { id: string | null | undefined; v: number | string | null | undefined }) {
  return <>{qtyText(useWeights(), id, v)}</>
}

/**
 * إدخال كمية منتج. منتجات الوزن تُدخل بالجرام، وتُعاد القيمة دائماً بوحدة المنتج (الكيلو) كما تُحفظ في قاعدة البيانات.
 * الحقل الفارغ يُعيد 0، والوسيط الثاني هو النص كما كُتب.
 */
export function QtyInput({ id, value, onValue, max, ...p }: {
  id: string | null | undefined; value: number | string | null | undefined; onValue: (v: number, raw: string) => void; max?: number
} & Omit<InputHTMLAttributes<HTMLInputElement>, 'value' | 'onChange' | 'max' | 'id'>) {
  const w = useWeights()
  const g = id ? w[id] : undefined
  const empty = value === '' || value == null
  const limit = (v: number) => (max == null ? v : Math.min(v, max))
  if (!g) return <Input type="number" min={0} step="any" {...p} max={max} value={empty ? '' : value!} onChange={(e) => onValue(limit(Number(e.target.value)), e.target.value)} />
  return (
    <span className="flex items-center gap-1">
      {/* عرض يكفي 5 خانات: القص يُظهر «2500 جرام» كأنها 500 */}
      <Input type="number" inputMode="numeric" {...p} className={clsx(p.className, '!min-w-[6rem] !px-2')} min={0} step={1} max={max == null ? undefined : toGrams(max, g)} value={empty ? '' : toGrams(value, g)}
        onChange={(e) => onValue(limit(fromGrams(Number(e.target.value), g)), e.target.value)} />
      <span className="shrink-0 text-xs text-stone-500">جرام</span>
    </span>
  )
}
