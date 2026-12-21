import { useEffect } from 'react'
import { ArrowUpCircle, Download, X } from 'lucide-react'
import { useAuth } from '@/store/auth.store'
import { APP_VERSION, updateUrl, useUpdate } from '@/store/update.store'
import { t } from '@/lib/i18n'

const EVERY = 2 * 3600_000

/** يفحص آخر إصدار بعد الدخول وكل ساعتين وعند العودة للتطبيق، ويعرض شريط التحديث إن كانت النسخة قديمة */
export function UpdateBar() {
  const userId = useAuth((s) => s.profile?.id)
  const { latest, available, snoozed, later } = useUpdate()

  useEffect(() => {
    if (!userId) return
    const run = () => { void useUpdate.getState().check() }
    const first = setTimeout(run, 4000) // بعد تسجيل الجهاز (fn_register_session)
    const timer = setInterval(run, EVERY)
    const back = () => { if (document.visibilityState === 'visible' && Date.now() - useUpdate.getState().checkedAt > 30 * 60_000) run() }
    document.addEventListener('visibilitychange', back)
    return () => { clearTimeout(first); clearInterval(timer); document.removeEventListener('visibilitychange', back) }
  }, [userId])

  if (!available || snoozed) return null
  return (
    <div role="status" className="flex shrink-0 items-center gap-3 border-b border-gold-300 bg-gold-50 px-3 py-2 text-gold-800 sm:px-4">
      <ArrowUpCircle className="h-6 w-6 shrink-0" />
      <div className="min-w-0 flex-1 leading-tight">
        <b className="block text-sm">{t('يتوفر تحديث جديد للتطبيق')} <span dir="ltr">{latest}</span></b>
        <span className="text-xs">{t('إصدارك الحالي')} <span dir="ltr">{APP_VERSION}</span></span>
      </div>
      <a href={updateUrl()} target="_blank" rel="noopener noreferrer" className="btn shrink-0 bg-brand-800 px-3 text-white hover:bg-brand-900"><Download className="h-4 w-4" /> {t('تحديث الآن')}</a>
      <button className="shrink-0 rounded-lg p-2 hover:bg-gold-100" onClick={later} title={t('ذكّرني غداً')} aria-label={t('ذكّرني غداً')}><X className="h-4 w-4" /></button>
    </div>
  )
}
