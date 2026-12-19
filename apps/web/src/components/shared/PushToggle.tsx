import { useEffect, useState } from 'react'
import { BellRing, BellOff, Loader2 } from 'lucide-react'
import { t } from '@/lib/i18n'
import { toast } from '@/store/toast.store'
import { disablePush, enablePush, getPushState, pushTurnedOff, type PushState } from '@/lib/push'

/** زر تفعيل / إيقاف الإشعارات على هذا الجهاز (المتصفح يشترط ضغطة من المستخدم لطلب الإذن) */
export function PushToggle({ compact = false }: { compact?: boolean }) {
  const [state, setState] = useState<PushState | null>(null)
  const [off, setOff] = useState(pushTurnedOff())
  const [busy, setBusy] = useState(false)
  useEffect(() => { getPushState().then(setState).catch(() => setState('unavailable')) }, [])

  if (!state || state === 'unavailable') return null
  const on = state === 'granted' && !off
  const cls = compact
    ? 'flex w-full items-center gap-2 px-4 py-2 text-xs text-brand-700 hover:bg-cream-100 disabled:opacity-60'
    : 'inline-flex items-center gap-2 rounded-xl border border-cream-400 bg-surface px-4 py-2 text-sm text-brand-700 hover:bg-cream-100 disabled:opacity-60'

  const click = async () => {
    if (state === 'ios-install') {
      toast.info(t('على iPhone تعمل الإشعارات بعد تثبيت النظام: زر المشاركة ثم «إضافة إلى الشاشة الرئيسية»، وافتحه من الأيقونة'))
      return
    }
    if (state === 'denied') {
      toast.error(t('الإشعارات محظورة لهذا الموقع — اسمح بها من إعدادات المتصفح أو الجهاز ثم أعد المحاولة'))
      return
    }
    setBusy(true)
    try {
      if (on) {
        await disablePush(true)
        setOff(true)
        toast.info(t('أُوقفت الإشعارات على هذا الجهاز'))
      } else {
        const r = await enablePush(true)
        setState(r)
        setOff(false)
        if (r === 'granted') toast.success(t('ستصلك الإشعارات على هذا الجهاز حتى والنظام مغلق'))
        else if (r === 'denied') toast.error(t('الإشعارات محظورة لهذا الموقع — اسمح بها من إعدادات المتصفح أو الجهاز ثم أعد المحاولة'))
      }
    } catch {
      toast.error(t('تعذّر تفعيل الإشعارات على هذا الجهاز'))
    } finally {
      setBusy(false)
    }
  }

  const Icon = busy ? Loader2 : on ? BellOff : BellRing
  return (
    <button type="button" onClick={click} disabled={busy} className={cls}>
      <Icon className={`h-4 w-4 ${busy ? 'animate-spin' : ''}`} />
      {on ? t('إيقاف الإشعارات على هذا الجهاز') : t('تفعيل الإشعارات على هذا الجهاز')}
    </button>
  )
}
