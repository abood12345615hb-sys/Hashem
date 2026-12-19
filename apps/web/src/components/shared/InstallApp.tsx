import { useEffect, useState } from 'react'
import { Download, X, Share, PlusSquare } from 'lucide-react'
import { t } from '@/lib/i18n'
import { isIOS, useCanInstall, useInstall } from '@/lib/pwaInstall'
import { toast } from '@/store/toast.store'

const SEEN_KEY = 'hashim-install-banner-seen'

/**
 * زر «تنزيل التطبيق» في الشريط العلوي بجانب الإشعارات — ظاهر دائماً.
 * إن كان التطبيق مثبّتاً (أو نفتحه من داخل التطبيق نفسه) تظهر رسالة «التطبيق مثبّت بالفعل» بدل نافذة التثبيت.
 */
export function InstallButton() {
  const install = useInstall((s) => s.install)
  const [busy, setBusy] = useState(false)

  const onClick = async () => {
    if (busy) return
    setBusy(true)
    try {
      const r = await install()
      if (r === 'installed') toast.success(t('التطبيق مثبّت بالفعل على هذا الجهاز'))
      else if (r === 'likely-installed') toast.success(t('التطبيق مثبّت بالفعل على هذا الجهاز — تجده على سطح المكتب أو في قائمة التطبيقات'))
      else if (r === 'accepted') toast.success(t('تم تثبيت التطبيق بنجاح'))
      else if (r === 'unsupported') toast.info(t('متصفحك لا يدعم التثبيت المباشر — افتح النظام من Chrome أو Edge ثم اضغط «تنزيل التطبيق»'))
    } finally {
      setBusy(false)
    }
  }

  return (
    <button
      onClick={() => void onClick()}
      disabled={busy}
      title={t('تنزيل التطبيق')}
      aria-label={t('تنزيل التطبيق')}
      className="flex items-center gap-1.5 rounded-xl border border-gold-300/70 bg-gold-50 px-2.5 py-1.5 text-xs font-semibold text-gold-800 transition hover:bg-gold-100 active:scale-[.98] disabled:opacity-60 sm:px-3"
    >
      <Download className="h-4 w-4" />
      <span className="hidden sm:inline">{t('تنزيل التطبيق')}</span>
    </button>
  )
}

/** إشعار يظهر عند أول فتح للتطبيق/الموقع لعرض تنزيل التطبيق، ولا يتكرر بعد الإغلاق */
export function InstallBanner() {
  const can = useCanInstall()
  const install = useInstall((s) => s.install)
  const [show, setShow] = useState(false)

  useEffect(() => {
    if (!can) { setShow(false); return }
    let seen = false
    try { seen = localStorage.getItem(SEEN_KEY) === '1' } catch { /* التخزين غير متاح */ }
    if (seen) return
    const id = setTimeout(() => setShow(true), 1500)
    return () => clearTimeout(id)
  }, [can])

  const close = () => {
    setShow(false)
    try { localStorage.setItem(SEEN_KEY, '1') } catch { /* تجاهل */ }
  }

  if (!show) return null
  return (
    <div className="fixed inset-x-3 bottom-3 z-[60] sm:inset-x-auto sm:bottom-5 sm:start-5 sm:w-[380px]" style={{ paddingBottom: 'env(safe-area-inset-bottom)' }} role="dialog" aria-label={t('تنزيل التطبيق')}>
      <div className="card flex items-center gap-3 border border-gold-300/60 bg-surface p-3 shadow-soft">
        <img src="/icons/icon-192.png" alt="" className="h-14 w-14 shrink-0 rounded-2xl border border-cream-300" />
        <div className="min-w-0 flex-1">
          <div className="text-sm font-bold text-brand-900">{t('ثبّت تطبيق هاشم للطيب')}</div>
          <div className="text-xs text-stone-500">{t('وصول أسرع من شاشتك الرئيسية ويعمل بشكل أفضل')}</div>
        </div>
        <button className="btn bg-brand-800 px-3 text-white hover:bg-brand-900" onClick={() => { void install(); close() }}>{t('تنزيل')}</button>
        <button className="rounded-lg p-1.5 text-stone-400 hover:bg-cream-200" onClick={close} aria-label={t('إغلاق')}><X className="h-4 w-4" /></button>
      </div>
    </div>
  )
}

/** إرشادات iOS: سفاري لا يدعم نافذة التثبيت التلقائية، فتُعرض خطوات «إضافة إلى الشاشة الرئيسية» */
export function IosInstallHelp() {
  const open = useInstall((s) => s.iosHelp)
  const setOpen = useInstall((s) => s.setIosHelp)
  if (!open || !isIOS()) return null
  return (
    <div className="fixed inset-0 z-[70] flex items-end justify-center bg-black/40 p-3 sm:items-center" onClick={() => setOpen(false)}>
      <div className="card w-full max-w-sm bg-surface p-5" onClick={(e) => e.stopPropagation()} style={{ paddingBottom: 'calc(1.25rem + env(safe-area-inset-bottom))' }}>
        <div className="mb-3 flex items-center gap-3">
          <img src="/icons/icon-192.png" alt="" className="h-12 w-12 rounded-2xl border border-cream-300" />
          <b className="text-brand-900">{t('تثبيت هاشم للطيب على الآيفون')}</b>
        </div>
        <ol className="space-y-3 text-sm text-stone-700">
          <li className="flex items-start gap-2"><Share className="mt-0.5 h-5 w-5 shrink-0 text-brand-600" /><span>{t('اضغط زر المشاركة في أسفل متصفح سفاري')}</span></li>
          <li className="flex items-start gap-2"><PlusSquare className="mt-0.5 h-5 w-5 shrink-0 text-brand-600" /><span>{t('اختر «إضافة إلى الشاشة الرئيسية»')}</span></li>
          <li className="flex items-start gap-2"><Download className="mt-0.5 h-5 w-5 shrink-0 text-brand-600" /><span>{t('اضغط «إضافة» وسيظهر التطبيق بشعار هاشم')}</span></li>
        </ol>
        <button className="btn mt-4 w-full bg-brand-800 text-white hover:bg-brand-900" onClick={() => setOpen(false)}>{t('حسناً')}</button>
      </div>
    </div>
  )
}
