import { useEffect, useState } from 'react'
import { Download, X, Share, PlusSquare, MoreHorizontal, Check, Copy, ArrowDown, ArrowUp, ArrowUpCircle, ChevronDown, Globe, Monitor, Smartphone } from 'lucide-react'
import { t } from '@/lib/i18n'
import { useDismiss } from '@/hooks/useDismiss'
import { isIOS, iosBrowser, iosIsRtl, useCanInstall, useInstall, type IosBrowser } from '@/lib/pwaInstall'
import { toast } from '@/store/toast.store'
import { DOWNLOADS, devicePlatform, type DevicePlatform } from '@/lib/downloads'
import { APP_VERSION, updateUrl, useUpdate } from '@/store/update.store'
import { devicePlatform as appKind } from '@/lib/device'

const SEEN_KEY = 'hashim-install-banner-seen'

/**
 * زر «تنزيل التطبيق» في الشريط العلوي بجانب الإشعارات — ظاهر دائماً، ويفتح قائمة:
 *  - تثبيت كتطبيق ويب (أو رسالة «مثبّت بالفعل»، أو إرشادات الآيفون)
 *  - تنزيل نسخة Windows أو Android مباشرة (آخر إصدار، بدون فتح أي صفحة)
 * الخيار المناسب لجهاز المستخدم يظهر أولاً بعلامة «مُوصى به».
 */
export function InstallButton() {
  const install = useInstall((s) => s.install)
  const [open, setOpen] = useState(false)
  const box = useDismiss<HTMLDivElement>(open, () => setOpen(false))
  const [busy, setBusy] = useState(false)
  const platform = devicePlatform()
  const { latest, available } = useUpdate()
  const label = available ? t('تحديث متوفر') : t('تنزيل التطبيق')

  const installWeb = async () => {
    if (busy) return
    setBusy(true)
    setOpen(false)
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

  type Item = { key: string; icon: typeof Download; title: string; desc: string; href?: string; onClick?: () => void; for: DevicePlatform[] }
  const items: Item[] = [
    { key: 'web', icon: Globe, title: t('تثبيت كتطبيق ويب'), desc: platform === 'ios' ? t('للآيفون والآيباد — إضافة إلى الشاشة الرئيسية') : t('بدون تنزيل ملفات — من المتصفح مباشرة'), onClick: () => void installWeb(), for: ['ios', 'other'] },
    { key: 'win', icon: Monitor, title: t('نسخة Windows'), desc: t('ملف تثبيت للكمبيوتر (exe)'), href: DOWNLOADS.windows, for: ['windows'] },
    { key: 'android', icon: Smartphone, title: t('نسخة Android'), desc: t('لمعظم الهواتف الحديثة (apk)'), href: DOWNLOADS.android, for: ['android'] },
    { key: 'android-old', icon: Smartphone, title: t('Android للأجهزة القديمة'), desc: t('إن لم تعمل النسخة السابقة على هاتفك'), href: DOWNLOADS.androidOld, for: [] },
  ]
  const sorted = [...items].sort((a, b) => Number(b.for.includes(platform)) - Number(a.for.includes(platform)))

  return (
    <div ref={box} className="relative">
      <button
        onClick={() => setOpen((v) => !v)}
        disabled={busy}
        title={label}
        aria-label={label}
        aria-haspopup="menu"
        aria-expanded={open}
        className="relative flex items-center gap-1.5 rounded-xl border border-gold-300/70 bg-gold-50 px-2.5 py-1.5 text-xs font-semibold text-gold-800 transition hover:bg-gold-100 active:scale-[.98] disabled:opacity-60 sm:px-3"
      >
        <Download className="h-4 w-4" />
        <span className="hidden sm:inline">{label}</span>
        {available && <span aria-hidden className="absolute -end-1 -top-1 h-3 w-3 rounded-full border-2 border-cream-50 bg-red-600" />}
        <ChevronDown className={`hidden h-3.5 w-3.5 transition sm:block ${open ? 'rotate-180' : ''}`} />
      </button>

      {open && (
        <div role="menu" className="card fixed inset-x-2 top-16 z-50 overflow-hidden p-1.5 sm:absolute sm:inset-x-auto sm:end-0 sm:top-auto sm:mt-2 sm:w-80">
          {available && (
            <a role="menuitem" href={updateUrl()} target="_blank" rel="noopener noreferrer" onClick={() => setOpen(false)}
              className="mb-1 flex items-center gap-3 rounded-xl border border-gold-300 bg-gold-50 px-2.5 py-2.5 text-gold-800 transition hover:bg-gold-100">
              <ArrowUpCircle className="h-8 w-8 shrink-0" />
              <span className="min-w-0 flex-1">
                <span className="block text-sm font-bold">{t('تحديث متوفر')} <span dir="ltr">{latest}</span></span>
                <span className="block text-xs">{t('إصدارك الحالي')} <span dir="ltr">{APP_VERSION}</span></span>
              </span>
              <Download className="h-5 w-5 shrink-0" />
            </a>
          )}
          {!available && latest && (
            <div className="px-3 pt-2 text-xs text-stone-600">
              {appKind() === 'web' ? t('آخر إصدار للتطبيقات') : t('تطبيقك محدّث')} <b dir="ltr">{latest}</b>
            </div>
          )}
          <div className="px-3 pb-1.5 pt-2 text-[11px] font-semibold text-stone-500">{t('اختر نسخة جهازك')}</div>
          {sorted.map((it, i) => {
            const recommended = i === 0 && it.for.includes(platform)
            const body = (
              <>
                <span className={`flex h-9 w-9 shrink-0 items-center justify-center rounded-xl ${recommended ? 'bg-brand-800 text-gold-200' : 'bg-cream-100 text-brand-700'}`}><it.icon className="h-[18px] w-[18px]" /></span>
                <span className="min-w-0 flex-1">
                  <span className="flex items-center gap-1.5 text-sm font-semibold text-brand-900">
                    {it.title}
                    {recommended && <span className="rounded-full bg-gold-100 px-1.5 py-0.5 text-[10px] font-semibold text-gold-800">{t('مُوصى به')}</span>}
                  </span>
                  <span className="block text-xs text-stone-500">{it.desc}</span>
                </span>
                {it.href && <Download className="h-4 w-4 shrink-0 text-stone-400" />}
              </>
            )
            const cls = 'flex w-full items-center gap-3 rounded-xl px-2.5 py-2 text-start transition hover:bg-cream-100 focus-visible:bg-cream-100 focus-visible:outline-none'
            return it.href ? (
              <a key={it.key} role="menuitem" href={it.href} target="_blank" rel="noopener noreferrer" className={cls} onClick={() => setOpen(false)}>{body}</a>
            ) : (
              <button key={it.key} role="menuitem" type="button" className={cls} onClick={it.onClick}>{body}</button>
            )
          })}
          <div className="mt-1 border-t border-cream-200 px-3 py-2 text-[11px] leading-relaxed text-stone-500">{t('النسخ تُنزَّل دائماً بآخر إصدار. على أندرويد اسمح بالتثبيت من هذا المصدر إن طُلب منك.')}</div>
        </div>
      )}
    </div>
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

type Step = { icon: typeof Share; text: string; hint?: string }

/** خطوات الإضافة حسب المتصفح على iOS (أسماء الأزرار كما تظهر في واجهة iOS العربية) */
function iosSteps(kind: IosBrowser): Step[] {
  const add: Step = { icon: PlusSquare, text: t('اختر «إضافة إلى الشاشة الرئيسية»'), hint: t('إن لم تجده، مرّر القائمة للأسفل أو اضغط «عرض المزيد»') }
  const confirm: Step = { icon: Check, text: t('اضغط «إضافة» في أعلى الشاشة'), hint: t('سيظهر التطبيق بشعار هاشم على الشاشة الرئيسية ويفتح بملء الشاشة') }
  switch (kind) {
    case 'safari26':
      return [
        { icon: MoreHorizontal, text: t('اضغط زر «⋯» في الشريط السفلي بجانب العنوان'), hint: t('السهم المتحرك يشير إلى مكانه') },
        { icon: Share, text: t('اختر «مشاركة»') },
        add,
        { icon: Check, text: t('تأكد أن «فتح كتطبيق ويب» مفعّل، ثم اضغط «إضافة»'), hint: confirm.hint },
      ]
    case 'safari':
      return [{ icon: Share, text: t('اضغط زر المشاركة في منتصف الشريط السفلي'), hint: t('المربع الذي يخرج منه سهم للأعلى — السهم المتحرك يشير إليه') }, add, confirm]
    case 'ipad':
      return [{ icon: Share, text: t('اضغط زر المشاركة في أعلى الشاشة بجانب شريط العنوان'), hint: t('السهم المتحرك يشير إلى مكانه') }, add, confirm]
    case 'chrome':
      return [{ icon: Share, text: t('اضغط زر المشاركة داخل شريط العنوان في أعلى الشاشة'), hint: t('السهم المتحرك يشير إلى مكانه') }, add, confirm]
    case 'menu':
      return [{ icon: MoreHorizontal, text: t('افتح قائمة المتصفح «⋯» في الأسفل') }, { icon: Share, text: t('اختر «مشاركة»') }, add, confirm]
    default:
      return []
  }
}

/** سهم متحرك يشير إلى زر المشاركة/القائمة في شريط المتصفح نفسه (خارج الصفحة) */
function PointerArrow({ kind }: { kind: IosBrowser }) {
  const rtl = iosIsRtl()
  // المواضع تقريبية حسب تصميم كل متصفح، وتنعكس في واجهة iOS العربية
  const pos: Record<string, string> = {
    safari26: `bottom-1 ${rtl ? 'left-3' : 'right-3'}`,
    safari: 'bottom-1 left-1/2 -translate-x-1/2',
    menu: `bottom-1 ${rtl ? 'left-3' : 'right-3'}`,
    ipad: `top-1 ${rtl ? 'left-24' : 'right-24'}`,
    chrome: `top-1 ${rtl ? 'left-12' : 'right-12'}`,
  }
  if (!pos[kind]) return null
  const up = kind === 'ipad' || kind === 'chrome'
  const Arrow = up ? ArrowUp : ArrowDown
  return (
    <div aria-hidden className={`pointer-events-none fixed z-[71] ${pos[kind]}`} style={up ? { top: 'calc(env(safe-area-inset-top) + 4px)' } : { bottom: 'calc(env(safe-area-inset-bottom) + 4px)' }}>
      <div className="flex h-12 w-12 items-center justify-center rounded-full bg-gold-500 text-white shadow-lg ring-4 ring-gold-200/70 motion-safe:animate-bounce">
        <Arrow className="h-7 w-7" strokeWidth={2.75} />
      </div>
    </div>
  )
}

/**
 * إرشادات iOS: لا يسمح Safari لأي موقع بفتح نافذة التثبيت تلقائياً (قيد من Apple)،
 * فتُعرض خطوات «إضافة إلى الشاشة الرئيسية» المطابقة لمتصفح المستخدم وإصداره، مع سهم يشير إلى الزر الصحيح.
 */
export function IosInstallHelp() {
  const open = useInstall((s) => s.iosHelp)
  const setOpen = useInstall((s) => s.setIosHelp)
  const [copied, setCopied] = useState(false)
  if (!open || !isIOS()) return null

  const kind = iosBrowser()
  const steps = iosSteps(kind)
  const arrowAtBottom = kind === 'safari26' || kind === 'safari' || kind === 'menu'
  const close = () => { setOpen(false); setCopied(false) }
  const copyLink = async () => {
    try { await navigator.clipboard.writeText(location.origin); setCopied(true) } catch { /* الحافظة غير متاحة */ }
  }

  return (
    <div
      className={`fixed inset-0 z-[70] flex justify-center bg-black/45 p-3 ${arrowAtBottom ? 'items-start pt-[calc(env(safe-area-inset-top)+12px)]' : 'items-end pb-[calc(env(safe-area-inset-bottom)+12px)]'}`}
      onClick={close}
      role="dialog"
      aria-modal="true"
      aria-labelledby="ios-install-title"
    >
      <PointerArrow kind={kind} />
      <div className="card relative w-full max-w-sm bg-surface p-5 shadow-soft" onClick={(e) => e.stopPropagation()}>
        <button className="absolute end-3 top-3 rounded-lg p-1.5 text-stone-400 hover:bg-cream-200" onClick={close} aria-label={t('إغلاق')}><X className="h-4 w-4" /></button>
        <div className="mb-4 flex items-center gap-3 pe-6">
          <img src="/icons/icon-192.png" alt="" className="h-12 w-12 shrink-0 rounded-2xl border border-cream-300" />
          <div className="min-w-0">
            <b id="ios-install-title" className="block text-brand-900">{t('تثبيت هاشم للطيب على الآيفون')}</b>
            <span className="text-xs text-stone-500">{t('خطوات بسيطة تتم مرة واحدة فقط')}</span>
          </div>
        </div>

        {kind === 'inapp' ? (
          <div className="space-y-3 text-sm text-stone-700">
            <p>{t('هذا المتصفح داخل تطبيق آخر ولا يسمح بإضافة النظام إلى الشاشة الرئيسية.')}</p>
            <ol className="space-y-2">
              <li className="flex items-start gap-2"><span className="flex h-6 w-6 shrink-0 items-center justify-center rounded-full bg-brand-800 text-xs font-bold text-white">1</span><span>{t('انسخ رابط النظام من الزر أدناه')}</span></li>
              <li className="flex items-start gap-2"><span className="flex h-6 w-6 shrink-0 items-center justify-center rounded-full bg-brand-800 text-xs font-bold text-white">2</span><span>{t('افتح Safari والصق الرابط، ثم اضغط «تنزيل التطبيق» مرة أخرى')}</span></li>
            </ol>
            <button className="btn w-full border border-gold-300 bg-gold-50 text-gold-800 hover:bg-gold-100" onClick={() => void copyLink()}>
              {copied ? <><Check className="h-4 w-4" /> {t('تم نسخ الرابط')}</> : <><Copy className="h-4 w-4" /> {t('نسخ الرابط')}</>}
            </button>
          </div>
        ) : (
          <ol className="space-y-3">
            {steps.map((st, i) => (
              <li key={i} className="flex items-start gap-3">
                <span className="relative flex h-9 w-9 shrink-0 items-center justify-center rounded-xl bg-cream-100 text-brand-700">
                  <st.icon className="h-5 w-5" />
                  <span className="absolute -top-1.5 -start-1.5 flex h-5 w-5 items-center justify-center rounded-full bg-brand-800 text-[11px] font-bold text-white">{i + 1}</span>
                </span>
                <div className="min-w-0 pt-1 text-sm">
                  <div className="font-medium text-stone-800">{st.text}</div>
                  {st.hint && <div className="mt-0.5 text-xs text-stone-500">{st.hint}</div>}
                </div>
              </li>
            ))}
          </ol>
        )}

        <button className="btn mt-5 w-full bg-brand-800 text-white hover:bg-brand-900" onClick={close}>{t('حسناً')}</button>
        <p className="mt-2 text-center text-[11px] text-stone-400">{t('Apple لا تسمح للمواقع بالتثبيت التلقائي على الآيفون، لذلك تتم الإضافة يدوياً')}</p>
      </div>
    </div>
  )
}
