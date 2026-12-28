import clsx from 'clsx'
import { Field, Input } from '@/components/ui/Field'
import { toISODate } from '@/lib/formatters'

/** الفترة المنتهية اليوم: تبدأ قبل عدد من الأشهر، في اليوم التالي لنظيره (شهر كامل لا شهر ويوم) */
export const lastMonths = (n: number) => {
  const now = new Date(), y = now.getFullYear(), m = now.getMonth() - n
  // 31/12 ناقص 3 أشهر = 30/9: لا يقفز إلى الشهر التالي إن كان الشهر أقصر
  const day = Math.min(now.getDate(), new Date(y, m + 1, 0).getDate())
  return { from: toISODate(new Date(y, m, day + 1)), to: toISODate(now) }
}
const PRESETS: [string, number][] = [['شهر', 1], ['3 أشهر', 3], ['6 أشهر', 6], ['سنة', 12]]

export interface Period { from: string; to: string }

/** فترة الجرد: اختصار جاهز أو من تاريخ إلى تاريخ */
export function PeriodPicker({ value, onChange }: { value: Period; onChange: (p: Period) => void }) {
  return (
    <div className="flex flex-wrap items-end gap-3">
      <div className="flex flex-wrap gap-2">
        {PRESETS.map(([label, n]) => {
          const p = lastMonths(n), on = p.from === value.from && p.to === value.to
          return <button key={n} type="button" onClick={() => onChange(p)}
            className={clsx('rounded-xl border px-3 py-2 text-sm font-semibold', on ? 'border-brand-700 bg-brand-50 text-brand-800' : 'border-cream-400 bg-surface text-brand-500')}>{label}</button>
        })}
      </div>
      <Field label="من تاريخ"><Input type="date" value={value.from} max={value.to || undefined} onChange={(e) => onChange({ ...value, from: e.target.value })} className="w-40" /></Field>
      <Field label="إلى تاريخ"><Input type="date" value={value.to} min={value.from || undefined} onChange={(e) => onChange({ ...value, to: e.target.value })} className="w-40" /></Field>
    </div>
  )
}
