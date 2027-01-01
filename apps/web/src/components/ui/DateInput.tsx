import { forwardRef, useState, type InputHTMLAttributes } from 'react'
import { CalendarDays, Clock } from 'lucide-react'
import clsx from 'clsx'

const LAYOUT = /^!?(-?m[trblxyse]?-|w-|min-w-|max-w-|flex-|grow|shrink|col-|row-|sm:|md:|lg:)/
const EMPTY: Record<string, string> = { date: 'yyyy/mm/dd', month: 'yyyy/mm', time: '--:--' }

/**
 * حقل تاريخ/شهر/وقت يعرض دائماً بصيغة 2026/12/13 مهما كانت لغة الجهاز.
 * منتقي التاريخ الأصلي يبقى كما هو؛ نخفي نصه وأيقونته (كروم الجوال يرسم الأيقونة فوق النص) ونعرض فوقه الصيغة الموحدة وأيقونتنا.
 */
export const DateInput = forwardRef<HTMLInputElement, InputHTMLAttributes<HTMLInputElement>>(
  ({ className, value, defaultValue, onChange, type = 'date', ...p }, ref) => {
    const [inner, setInner] = useState(String(defaultValue ?? ''))
    const iso = String(value ?? inner)
    const classes = (className ?? '').split(/\s+/).filter(Boolean)
    const outer = classes.filter((c) => LAYOUT.test(c))
    const Icon = type === 'time' ? Clock : CalendarDays
    return (
      <span className={clsx('relative block min-w-0', !outer.some((c) => /^!?w-/.test(c)) && 'w-full', outer)}>
        <input ref={ref} {...p} type={type} value={value} defaultValue={defaultValue}
          onChange={(e) => { setInner(e.target.value); onChange?.(e) }}
          className={clsx('input date-input', classes.filter((c) => !LAYOUT.test(c)))} />
        <span aria-hidden className={clsx('date-text pointer-events-none absolute inset-y-0 start-3.5 flex items-center whitespace-nowrap text-sm tabular-nums', iso ? 'text-brand-900' : 'text-brand-300', p.disabled && 'opacity-50')}>
          <bdi dir="ltr">{iso ? iso.slice(0, 10).replace(/-/g, '/') : EMPTY[type]}</bdi>
        </span>
        <Icon aria-hidden className={clsx('pointer-events-none absolute end-3 top-1/2 h-4 w-4 -translate-y-1/2 text-gold-600', p.disabled && 'opacity-50')} />
      </span>
    )
  },
)
DateInput.displayName = 'DateInput'
