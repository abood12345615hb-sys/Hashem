import { create } from 'zustand'

/** الوضع: light | dark | system (يتبع جهاز المستخدم). يُحفظ محلياً ويُطبَّق على <html class="dark"> */
export type ThemeMode = 'light' | 'dark' | 'system'
const KEY = 'hashim.theme'

const stored = (): ThemeMode => { try { const v = localStorage.getItem(KEY); return v === 'light' || v === 'dark' || v === 'system' ? v : 'system' } catch { return 'system' } }
const systemDark = () => typeof matchMedia === 'function' && matchMedia('(prefers-color-scheme: dark)').matches
export const resolveDark = (m: ThemeMode) => (m === 'system' ? systemDark() : m === 'dark')

export function applyTheme(mode: ThemeMode) {
  const dark = resolveDark(mode)
  const el = document.documentElement
  el.classList.toggle('dark', dark)
  el.style.colorScheme = dark ? 'dark' : 'light'
  document.querySelector('meta[name="theme-color"]')?.setAttribute('content', dark ? '#1f1710' : '#2e2014')
}

interface ThemeState { mode: ThemeMode; dark: boolean; setMode: (m: ThemeMode) => void; toggle: () => void }

export const useTheme = create<ThemeState>((set, get) => ({
  mode: stored(),
  dark: resolveDark(stored()),
  setMode: (mode) => {
    try { localStorage.setItem(KEY, mode) } catch { /* ignore */ }
    applyTheme(mode); set({ mode, dark: resolveDark(mode) })
  },
  toggle: () => get().setMode(get().dark ? 'light' : 'dark'),
}))

/** يُستدعى مرة عند الإقلاع: يطبّق الوضع، ويتابع تغيّر وضع الجهاز، ويفرض الفاتح أثناء الطباعة */
export function initTheme() {
  applyTheme(useTheme.getState().mode)
  if (typeof matchMedia === 'function') {
    matchMedia('(prefers-color-scheme: dark)').addEventListener('change', () => {
      const { mode } = useTheme.getState()
      if (mode === 'system') { applyTheme(mode); useTheme.setState({ dark: resolveDark(mode) }) }
    })
  }
  let wasDark = false
  window.addEventListener('beforeprint', () => { wasDark = document.documentElement.classList.contains('dark'); if (wasDark) document.documentElement.classList.remove('dark') })
  window.addEventListener('afterprint', () => { if (wasDark) document.documentElement.classList.add('dark') })
}
