import { forwardRef, useState, type InputHTMLAttributes } from 'react'
import clsx from 'clsx'

const LAYOUT = /^!?(-?m[trblxyse]?-|w-|min-w-|max-w-|flex-|grow|shrink|col-|row-|sm:|md:|lg:)/

/**
 * حقل تاريخ يعرض دائماً بصيغة 2026/12/13 مهما كانت لغة الجهاز.
 * منتقي التاريخ الأصلي يبقى كما هو؛ نخفي نصه فقط ونعرض فوقه الصيغة الموحدة.
 */
export const DateInput = forwardRef<HTMLInputElement, InputHTMLAttributes<HTMLInputElement>>(
  ({ className, value, defaultValue, onChange, ...p }, ref) => {
    const [inner, setInner] = useState(String(defaultValue ?? ''))
    const iso = String(value ?? inner)
    const classes = (className ?? '').split(/\s+/).filter(Boolean)
    const outer = classes.filter((c) => LAYOUT.test(c))
    return (
      <span className={clsx('relative block min-w-0', !outer.some((c) => /^!?w-/.test(c)) && 'w-full', outer)}>
        <input ref={ref} {...p} type="date" value={value} defaultValue={defaultValue}
          onChange={(e) => { setInner(e.target.value); onChange?.(e) }}
          className={clsx('input date-input', classes.filter((c) => !LAYOUT.test(c)))} />
        <span aria-hidden dir="ltr" className={clsx('date-text pointer-events-none absolute inset-y-0 left-3.5 flex items-center text-sm tabular-nums', iso ? 'text-brand-900' : 'text-brand-300', p.disabled && 'opacity-50')}>
          {iso ? iso.replaceAll('-', '/') : 'yyyy/mm/dd'}
        </span>
      </span>
    )
  },
)
DateInput.displayName = 'DateInput'
