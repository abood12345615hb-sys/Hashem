import { useEffect, useState } from 'react'
import { useQuery } from '@tanstack/react-query'
import { supabase } from '@/lib/supabase'
import { useAuth } from '@/store/auth.store'
import { toast } from '@/store/toast.store'

/** إعداد الخروج التلقائي عند الخمول (يحدده مدير النظام من الإعدادات › الأمان). ينطبق على الجميع حتى المدير. */
export const IDLE_KEY = 'security.idle_logout'
export type IdleSetting = { enabled: boolean; minutes: number }
const CFG_CACHE = 'hashim.idle_cfg'
const ACT_KEY = 'hashim.last_activity'
const WARN_SECONDS = 30
const EVENTS = ['mousemove', 'mousedown', 'keydown', 'touchstart', 'wheel', 'scroll', 'click'] as const

const cachedCfg = (): IdleSetting | undefined => { try { return JSON.parse(localStorage.getItem(CFG_CACHE) ?? 'null') ?? undefined } catch { return undefined } }

export function useIdleSetting() {
  return useQuery({
    queryKey: ['setting', IDLE_KEY],
    queryFn: async (): Promise<IdleSetting> => {
      const { data } = await supabase.from('settings').select('value').eq('key', IDLE_KEY).is('branch_id', null).maybeSingle()
      const v = (data?.value ?? {}) as Partial<IdleSetting>
      const cfg = { enabled: !!v.enabled, minutes: Math.max(1, Number(v.minutes) || 30) }
      try { localStorage.setItem(CFG_CACHE, JSON.stringify(cfg)) } catch { /* ignore */ }
      return cfg
    },
    initialData: cachedCfg, initialDataUpdatedAt: 0,   // النسخة المحلية للعمل دون اتصال فقط
    staleTime: 60_000, refetchInterval: 2 * 60_000,
  })
}

/** يُركَّب داخل المسارات المحمية: بعد مدة بلا أي حركة (ماوس/لمس/كتابة) يُسجَّل الخروج تلقائياً */
export function IdleLogout() {
  const signOut = useAuth((s) => s.signOut)
  const { data } = useIdleSetting()
  const enabled = !!data?.enabled
  const limit = Math.max(1, data?.minutes ?? 30) * 60_000
  const [left, setLeft] = useState<number | null>(null)

  useEffect(() => {
    if (!enabled) { setLeft(null); return }
    let last = Date.now(), wrote = 0, done = false
    const write = (n: number) => { try { localStorage.setItem(ACT_KEY, String(n)) } catch { /* ignore */ } }
    const mark = () => { last = Date.now(); if (last - wrote > 1000) { wrote = last; write(last) } }
    write(last)
    EVENTS.forEach((e) => window.addEventListener(e, mark, { passive: true, capture: true }))
    const tick = () => {
      if (done) return
      let shared = 0; try { shared = Number(localStorage.getItem(ACT_KEY)) || 0 } catch { /* ignore */ }   // نشاط من تبويب آخر
      const idle = Date.now() - Math.max(last, shared)
      if (idle >= limit) {
        done = true
        toast.info('تم تسجيل الخروج تلقائياً لعدم النشاط')
        void signOut()
        return
      }
      const remain = Math.ceil((limit - idle) / 1000)
      setLeft(remain <= WARN_SECONDS ? remain : null)
    }
    const id = window.setInterval(tick, 1000)
    document.addEventListener('visibilitychange', tick)
    return () => { done = true; window.clearInterval(id); document.removeEventListener('visibilitychange', tick); EVENTS.forEach((e) => window.removeEventListener(e, mark, { capture: true })) }
  }, [enabled, limit, signOut])

  if (!enabled || left == null) return null
  return (
    <div role="alert" className="no-print fixed inset-x-3 bottom-4 z-[100] mx-auto max-w-sm rounded-2xl border border-gold-500 bg-brand-900 p-4 text-center text-cream-50 shadow-xl">
      <div className="font-bold text-gold-300">سيتم تسجيل خروجك بعد {left} ثانية</div>
      <div className="mt-1 text-xs text-cream-200">لعدم وجود نشاط. حرّك الماوس أو المس الشاشة للبقاء داخل النظام.</div>
    </div>
  )
}
