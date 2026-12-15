import { create } from 'zustand'
import { supabase } from '@/lib/supabase'

export type PaneCount = 2 | 3 | 4
export interface WorkspacePrefs { count: PaneCount; views: (string | null)[]; collapsed: boolean; hidden: boolean; at: number }

const DEFAULT: WorkspacePrefs = { count: 2, views: [null, null, null, null], collapsed: false, hidden: false, at: 0 }
const key = (uid: string) => `hashim_erp_workspace_${uid}`
let timer: ReturnType<typeof setTimeout> | undefined

interface State {
  uid: string | null
  prefs: WorkspacePrefs
  active: number
  maximized: number | null
  ticks: number[]
  load: (uid: string) => Promise<void>
  update: (p: Partial<WorkspacePrefs>) => void
  setActive: (i: number) => void
  setMaximized: (i: number | null) => void
  refresh: (i: number) => void
}

export const useWorkspace = create<State>((set, get) => ({
  uid: null, prefs: DEFAULT, active: 0, maximized: null, ticks: [0, 0, 0, 0],

  // محلياً أولاً، ثم نسخة الحساب في Supabase إن كانت أحدث (من جهاز آخر)
  load: async (uid) => {
    if (get().uid === uid) return
    let local = DEFAULT
    try { local = { ...DEFAULT, ...JSON.parse(localStorage.getItem(key(uid)) ?? '{}') } } catch { /* تالف */ }
    set({ uid, prefs: local, active: 0, maximized: null })
    try {
      const { data } = await supabase.auth.getUser()
      const remote = data.user?.user_metadata?.workspace as WorkspacePrefs | undefined
      if (data.user?.id === uid && remote && remote.at > get().prefs.at) set({ prefs: { ...DEFAULT, ...remote } })
    } catch { /* دون اتصال */ }
  },

  update: (p) => {
    const { uid } = get()
    const prefs = { ...get().prefs, ...p, at: Date.now() }
    set({ prefs, active: Math.min(get().active, prefs.count - 1), maximized: p.count ? null : get().maximized })
    if (!uid) return
    try { localStorage.setItem(key(uid), JSON.stringify(prefs)) } catch { /* ممتلئ */ }
    clearTimeout(timer)
    timer = setTimeout(async () => {
      const { data } = await supabase.auth.getSession()
      if (data.session?.user.id === uid) void supabase.auth.updateUser({ data: { workspace: prefs } }).catch(() => {})
    }, 1500)
  },

  setActive: (active) => set({ active }),
  setMaximized: (maximized) => set({ maximized }),
  refresh: (i) => set({ ticks: get().ticks.map((t, k) => (k === i ? t + 1 : t)) }),
}))
