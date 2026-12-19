import { create } from 'zustand'
import { isNative } from './platform'

/** حدث التثبيت في كروم/إيدج/سامسونج (أندرويد والدسكتوب) — يُلتقط مبكراً قبل تحميل الواجهة */
type DeferredPrompt = Event & { prompt: () => Promise<void>; userChoice: Promise<{ outcome: 'accepted' | 'dismissed' }> }

export const isStandalone = () =>
  typeof window !== 'undefined' &&
  (window.matchMedia?.('(display-mode: standalone)').matches ||
    window.matchMedia?.('(display-mode: window-controls-overlay)').matches ||
    (navigator as any).standalone === true)

export const isIOS = () =>
  typeof navigator !== 'undefined' &&
  (/iphone|ipad|ipod/i.test(navigator.userAgent) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1))

/** داخل تطبيق مثبّت أصلاً (جوال Capacitor / ويندوز Electron / PWA مثبّت): لا حاجة لزر التنزيل */
export const isInstalledContext = () => isNative() || !!(window as any).hashimDesktop || isStandalone()

// يُحفظ عند نجاح التثبيت، ويُمسح إن عاد المتصفح يعرض التثبيت (أي أن التطبيق أُزيل)
const INSTALLED_KEY = 'hashim-pwa-installed'
const remember = (v: boolean) => { try { v ? localStorage.setItem(INSTALLED_KEY, '1') : localStorage.removeItem(INSTALLED_KEY) } catch { /* التخزين غير متاح */ } }
const remembered = () => { try { return localStorage.getItem(INSTALLED_KEY) === '1' } catch { return false } }

/** نتيجة الضغط على «تنزيل التطبيق» — تعرضها الواجهة للمستخدم */
export type InstallResult = 'accepted' | 'dismissed' | 'installed' | 'likely-installed' | 'ios-help' | 'unsupported'

/** هل يدعم المتصفح التثبيت المباشر (كروم / إيدج / سامسونج)؟ */
const supportsPrompt = () => typeof window !== 'undefined' && 'onbeforeinstallprompt' in window

/**
 * هل التطبيق مثبّت على هذا الجهاز؟
 *  - 'yes': مؤكد (نحن داخل التطبيق، أو ثُبّت من هذا المتصفح، أو يؤكده المتصفح)
 *  - 'likely': كروم/إيدج لا يعرضان نافذة التثبيت حين يكون التطبيق مثبّتاً — والنافذة غير متاحة الآن
 *  - 'no': متصفح لا يدعم التثبيت المباشر (فايرفوكس مثلاً)
 */
export async function detectInstalled(): Promise<'yes' | 'likely' | 'no'> {
  if (isInstalledContext() || useInstall.getState().installed || remembered()) return 'yes'
  const nav = navigator as any
  if (typeof nav.getInstalledRelatedApps === 'function') {
    try { if ((await nav.getInstalledRelatedApps()).length > 0) return 'yes' } catch { /* غير مدعوم */ }
  }
  if (!useInstall.getState().deferred && supportsPrompt()) return 'likely'
  return 'no'
}

interface InstallState {
  deferred: DeferredPrompt | null
  installed: boolean
  iosHelp: boolean
  setIosHelp: (v: boolean) => void
  install: () => Promise<InstallResult>
}

export const useInstall = create<InstallState>((set, get) => ({
  deferred: null,
  installed: remembered(),
  iosHelp: false,
  setIosHelp: (v) => set({ iosHelp: v }),
  install: async () => {
    const d = get().deferred
    if (d) {
      await d.prompt()
      const { outcome } = await d.userChoice.catch(() => ({ outcome: 'dismissed' as const }))
      set({ deferred: null, installed: outcome === 'accepted' })
      if (outcome === 'accepted') remember(true)
      return outcome
    }
    if (isInstalledContext()) return 'installed'
    if (isIOS()) { set({ iosHelp: true }); return 'ios-help' }
    const st = await detectInstalled()
    return st === 'yes' ? 'installed' : st === 'likely' ? 'likely-installed' : 'unsupported'
  },
}))

if (typeof window !== 'undefined') {
  window.addEventListener('beforeinstallprompt', (e) => {
    e.preventDefault()
    remember(false) // المتصفح يعرض التثبيت ⇒ التطبيق غير مثبّت حالياً
    useInstall.setState({ deferred: e as DeferredPrompt, installed: false })
  })
  window.addEventListener('appinstalled', () => { remember(true); useInstall.setState({ deferred: null, installed: true }) })
}

/** هل يمكن عرض زر/إشعار التنزيل الآن؟ */
export function useCanInstall() {
  const deferred = useInstall((s) => s.deferred)
  const installed = useInstall((s) => s.installed)
  if (typeof window === 'undefined' || installed || isInstalledContext()) return false
  return !!deferred || isIOS()
}
