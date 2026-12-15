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

interface InstallState {
  deferred: DeferredPrompt | null
  installed: boolean
  iosHelp: boolean
  setIosHelp: (v: boolean) => void
  install: () => Promise<void>
}

export const useInstall = create<InstallState>((set, get) => ({
  deferred: null,
  installed: false,
  iosHelp: false,
  setIosHelp: (v) => set({ iosHelp: v }),
  install: async () => {
    const d = get().deferred
    if (d) {
      await d.prompt()
      const { outcome } = await d.userChoice.catch(() => ({ outcome: 'dismissed' as const }))
      set({ deferred: null, installed: outcome === 'accepted' })
    } else if (isIOS()) {
      set({ iosHelp: true })
    }
  },
}))

if (typeof window !== 'undefined') {
  window.addEventListener('beforeinstallprompt', (e) => {
    e.preventDefault()
    useInstall.setState({ deferred: e as DeferredPrompt })
  })
  window.addEventListener('appinstalled', () => useInstall.setState({ deferred: null, installed: true }))
}

/** هل يمكن عرض زر/إشعار التنزيل الآن؟ */
export function useCanInstall() {
  const deferred = useInstall((s) => s.deferred)
  const installed = useInstall((s) => s.installed)
  if (typeof window === 'undefined' || installed || isInstalledContext()) return false
  return !!deferred || isIOS()
}
