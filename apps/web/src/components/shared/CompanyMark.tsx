import { useEffect, useState } from 'react'
import clsx from 'clsx'
import { useBranding } from '@/hooks/useLookups'

/** شعار الشركة (من قاعدة البيانات) أينما احتاجت الواجهة مربع هوية؛ وإن لم يوجد شعار تُعرض البادئة.
 *  className يحدد الحجم والتقويس (مثل: h-9 w-9 rounded-lg). */
export function CompanyMark({ className, fallback }: { className?: string; fallback: string }) {
  const { data } = useBranding()
  const logo = data?.logo_url || null
  const [broken, setBroken] = useState(false)
  useEffect(() => setBroken(false), [logo])
  if (logo && !broken) {
    return (
      <span className={clsx('inline-flex shrink-0 items-center justify-center overflow-hidden bg-white shadow-sm', className)}>
        <img src={logo} alt="" className="h-full w-full object-contain p-[10%]" onError={() => setBroken(true)} />
      </span>
    )
  }
  return (
    <span className={clsx('inline-flex shrink-0 items-center justify-center bg-gradient-to-br from-gold-300 to-gold-600 font-bold text-brand-950 shadow-gold', className)}>{fallback}</span>
  )
}
