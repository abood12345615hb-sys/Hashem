import { hasPermission } from '@/lib/permissions'
import { create } from 'zustand'
import { isNetworkError } from '@/lib/offline'
import type { Session } from '@supabase/supabase-js'
import { supabase } from '@/lib/supabase'
import { deviceLabel, devicePlatform, getDeviceId } from '@/lib/device'

export interface Profile {
  id: string
  full_name: string
  branch_id: string
  role_id: string
  employee_id: string | null
  is_active: boolean
  role: { code: string; name: string; all_branches: boolean }
  branch: { name: string; type: string }
}

interface AuthState {
  session: Session | null
  profile: Profile | null
  permissions: Set<string>
  loading: boolean
  /** حالة هذا الجهاز لدى الإدارة: trusted | pending (بانتظار الموافقة) | blocked (محظور) */
  deviceStatus: 'trusted' | 'pending' | 'blocked' | null
  registerSession: (event: 'login' | 'resume') => Promise<void>
  init: () => Promise<void>
  signIn: (identifier: string, password: string, expectedRole?: string) => Promise<void>
  /** idle: خروج تلقائي لعدم النشاط — من هذا الجهاز فقط، وتبقى إشعارات صاحبه تصل إليه */
  signOut: (idle?: boolean) => Promise<void>
  can: (module: string, action?: string) => boolean
}

// اسم المستخدم/الهاتف يتحول إلى بريد داخلي (انظر ملاحظة ملف SQL)
const toEmail = (id: string) => (id.includes('@') ? id.trim() : `${id.trim().toLowerCase()}@hashim.local`)

/** وقت آخر حركة للمستخدم على هذا الجهاز (يقرؤه IdleLogout) */
export const ACTIVITY_KEY = 'hashim.last_activity'

let initialized = false

// نسخة محلية من الملف والصلاحيات: تسمح بفتح نقطة البيع دون اتصال بعد آخر دخول ناجح
const PKEY = (uid: string) => `hashim.profile.${uid}`
function cachedProfile(uid: string) {
  try {
    const c = JSON.parse(localStorage.getItem(PKEY(uid)) ?? 'null')
    return c ? { profile: c.profile as Profile, permissions: new Set<string>(c.perms) } : null
  } catch { return null }
}

async function loadProfile(uid: string) {
  try {
    const r = await loadProfileRemote(uid)
    try { localStorage.setItem(PKEY(uid), JSON.stringify({ profile: r.profile, perms: [...r.permissions] })) } catch { /* ممتلئ */ }
    return r
  } catch (e) {
    const c = isNetworkError(e) ? cachedProfile(uid) : null
    if (c) return c
    throw e
  }
}

async function loadProfileRemote(uid: string) {
  const { data: p, error } = await supabase
    .from('profiles')
    // طلب واحد للملف وصلاحيات الدور والصلاحيات الخاصة: ثلاثة طلبات متتالية كانت تؤخر الفتح على الشبكات البطيئة
    .select('*, role:roles(code,name,all_branches,role_permissions(permission:permissions(module,action))), branch:branches(name,type), user_permissions(effect,permission:permissions(module,action))')
    .eq('id', uid)
    .single()
  if (error && isNetworkError(error)) throw error
  if (error || !p) throw new Error('لا يوجد ملف مستخدم مرتبط بهذا الحساب')
  if (!p.is_active) throw new Error('هذا الحساب موقوف')

  const { user_permissions: up, role: { role_permissions: rp, ...role }, ...rest } = p as any
  const perms = new Set<string>(
    (rp ?? []).map((r: any) => `${r.permission?.module}:${r.permission?.action}`),
  )
  // صلاحيات خاصة بهذا المستخدم: grant تضيف، deny تسحب (نفس منطق has_permission في الخادم)
  ;(up ?? []).forEach((r: any) => {
    const k = `${r.permission?.module}:${r.permission?.action}`
    if (r.effect === 'grant') perms.add(k); else perms.delete(k)
  })
  return { profile: { ...rest, role } as Profile, permissions: perms }
}

export const useAuth = create<AuthState>((set, get) => ({
  session: null,
  profile: null,
  permissions: new Set(),
  loading: true,
  deviceStatus: null,

  registerSession: async (event) => {
    try {
      const { data, error } = await supabase.rpc('fn_register_session', { p_device_id: getDeviceId(), p_platform: devicePlatform(), p_label: deviceLabel(), p_event: event })
      if (!error && data) set({ deviceStatus: (data as any).status })
    } catch { /* دون اتصال: يُعاد التسجيل لاحقاً */ }
  },

  init: async () => {
    if (initialized) return
    initialized = true
    try {
      // مهلة 10 ثوانٍ حتى لا يبقى التطبيق معلّقاً إن تعذّر الوصول إلى Supabase
      const { data } = await Promise.race([
        supabase.auth.getSession(),
        new Promise<never>((_, rej) => setTimeout(() => rej(new Error('auth timeout')), 10000)),
      ])
      if (data.session) {
        try {
          const { profile, permissions } = await loadProfile(data.session.user.id)
          set({ session: data.session, profile, permissions })
          void get().registerSession('resume')
        } catch (e) {
          if (!isNetworkError(e)) await supabase.auth.signOut().catch(() => {})
        }
      }
    } catch (e) {
      console.error('[auth.init]', e)
    } finally {
      set({ loading: false })
    }

    // الصلاحيات التي تغيّرها الإدارة تصل للأجهزة المفتوحة عند العودة للبرنامج (كل دقيقتين على الأكثر) دون إعادة الدخول
    let checked = Date.now()
    const recheck = async () => {
      const uid = get().session?.user.id
      if (!uid || !navigator.onLine || Date.now() - checked < 120_000) return
      checked = Date.now()
      try {
        const r = await loadProfileRemote(uid)
        const now = get()
        if (now.session?.user.id !== uid) return
        const key = (p: Profile | null, s: Set<string>) => JSON.stringify([p, [...s].sort()])
        if (key(r.profile, r.permissions) === key(now.profile, now.permissions)) return
        try { localStorage.setItem(PKEY(uid), JSON.stringify({ profile: r.profile, perms: [...r.permissions] })) } catch { /* ممتلئ */ }
        set({ profile: r.profile, permissions: r.permissions })
      } catch { /* دون اتصال: تبقى النسخة الحالية، والخادم يفرض الصلاحيات دائماً */ }
    }
    document.addEventListener('visibilitychange', () => { if (!document.hidden) void recheck() })
    window.addEventListener('focus', () => void recheck())

    supabase.auth.onAuthStateChange(async (event, session) => {
      if (event === 'SIGNED_OUT') set({ session: null, profile: null, permissions: new Set(), deviceStatus: null })
      else if (event === 'TOKEN_REFRESHED' && session) { set({ session }); setTimeout(() => void recheck(), 0) }
    })
  },

  signIn: async (identifier, password, expectedRole) => {
    try { localStorage.setItem(ACTIVITY_KEY, String(Date.now())) } catch { /* ignore */ }
    const { data, error } = await supabase.auth.signInWithPassword({ email: toEmail(identifier), password })
    if (error) throw error
    try {
      const { profile, permissions } = await loadProfile(data.user.id)
      // الدخول حسب الدور: يجب أن يطابق دور الحساب الدور المختار في الشاشة
      if (expectedRole && profile.role.code !== expectedRole) {
        throw new Error(`الدور المختار لا يطابق حسابك. دور حسابك هو «${profile.role.name}». اختر الدور الصحيح.`)
      }
      set({ session: data.session, profile, permissions })
      await get().registerSession('login')
    } catch (e) {
      await supabase.auth.signOut()
      throw e
    }
  },

  signOut: async (idle = false) => {
    const uid = get().session?.user.id
    if (uid) try { localStorage.removeItem(PKEY(uid)) } catch { /* */ }
    const soon = <T,>(p: PromiseLike<T>) => Promise.race([p, new Promise<void>((r) => setTimeout(r, 3000))])   // شبكة بطيئة لا تُبقي الشاشة مفتوحة
    try { await soon(supabase.rpc('fn_log_event', { p_action: 'logout', p_module: 'security' })) } catch { /* دون اتصال */ }
    // هذا الجهاز لا يستقبل إشعارات حساب خرج منه
    if (!idle) try { const { disablePush } = await import('@/lib/push'); await soon(disablePush(false)) } catch { /* */ }
    // local يمحو الجلسة من الجهاز حتى دون اتصال، ولا يُخرج المستخدم من أجهزته الأخرى
    const { error } = idle ? { error: true } : await supabase.auth.signOut()
    if (error) await soon(supabase.auth.signOut({ scope: 'local' }))
    set({ session: null, profile: null, permissions: new Set(), deviceStatus: null })
  },

  can: (module, action = 'view') => {
    const { profile, permissions } = get()
    return hasPermission(profile, permissions, module, action)
  },
}))
