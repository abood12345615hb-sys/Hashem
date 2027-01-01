import { useEffect, useRef, useState } from 'react'
import { useQuery } from '@tanstack/react-query'
import { supabase } from '@/lib/supabase'
import { ACTIVITY_KEY, useAuth } from '@/store/auth.store'
import { toast } from '@/store/toast.store'

/** إعداد الخروج التلقائي عند الخمول (يحدده مدير النظام من الإعدادات › الأمان). ينطبق على الجميع حتى المدير. */
export const IDLE_KEY = 'security.idle_logout'
/** pos: هل يشمل شاشة نقطة البيع (اختيار المدير، مشمولة ما لم يستثنها) */
export type IdleSetting = { enabled: boolean; minutes: number; pos: boolean }
const CFG_CACHE = 'hashim.idle_cfg'
const WARN_SECONDS = 30
const EVENTS = ['mousemove', 'mousedown', 'keydown', 'touchstart', 'wheel'] as const

const cachedCfg = (): IdleSetting | undefined => { try { return JSON.parse(localStorage.getItem(CFG_CACHE) ?? 'null') ?? undefined } catch { return undefined } }

export function useIdleSetting() {
  return useQuery({
    queryKey: ['setting', IDLE_KEY],
    queryFn: async (): Promise<IdleSetting> => {
      const { data, error } = await supabase.from('settings').select('value').eq('key', IDLE_KEY).is('branch_id', null).maybeSingle()
      if (error) throw error   // انقطاع مؤقت: يبقى آخر إعداد محفوظ بدل اعتباره موقوفاً
      const v = (data?.value ?? {}) as Partial<IdleSetting>
      const cfg = { enabled: !!v.enabled, minutes: Math.max(1, Number(v.minutes) || 30), pos: v.pos !== false }
      try { localStorage.setItem(CFG_CACHE, JSON.stringify(cfg)) } catch { /* ignore */ }
      return cfg
    },
    initialData: cachedCfg, initialDataUpdatedAt: 0,   // النسخة المحلية للعمل دون اتصال فقط
    staleTime: 60_000, refetchInterval: 2 * 60_000,
  })
}

/** يُركَّب مرة واحدة في جذر التطبيق: يسري على كل المستخدمين وكل الشاشات، ونقطة البيع حسب اختيار المدير */
export function IdleLogout() {
  const uid = useAuth((s) => s.session?.user.id)
  return uid ? <IdleWatch key={uid} /> : null
}

const ALWAYS = Number.MAX_SAFE_INTEGER   // نقطة بيع مستثناة مفتوحة الآن
const readActivity = () => { try { return Math.min(Number(localStorage.getItem(ACTIVITY_KEY)) || 0, Date.now()) } catch { return 0 } }

function IdleWatch() {
  const signOut = useAuth((s) => s.signOut)
  const { data } = useIdleSetting()
  const limit = data?.enabled ? Math.max(1, data.minutes) * 60_000 : Infinity
  const cfg = useRef({ limit, pos: true })
  cfg.current = { limit, pos: data?.pos !== false }
  const [left, setLeft] = useState<number | null>(null)

  useEffect(() => {
    // آخر نشاط محفوظ: إغلاق التطبيق وفتحه بعد انتهاء المدة لا يُعيد المستخدم دون كلمة مرور
    let last = readActivity() || Date.now(), wrote = 0, done = false, x = -1, y = -1
    const save = (n: number) => { try { if (localStorage.getItem(ACTIVITY_KEY) !== String(n)) localStorage.setItem(ACTIVITY_KEY, String(n)) } catch { /* ignore */ } }
    save(last)
    const exempt = () => !cfg.current.pos && location.pathname === '/pos'
    const idle = () => Date.now() - Math.max(last, readActivity())   // يشمل النشاط في نافذة أخرى
    const leave = () => {
      if (done) return
      done = true
      toast.info('تم تسجيل الخروج تلقائياً لعدم النشاط')
      void signOut(true)
    }
    const mark = (e: Event) => {
      if (done) return
      if (e.type === 'mousemove') {
        const { screenX, screenY } = e as MouseEvent
        if (screenX === x && screenY === y) return   // حركة وهمية: المؤشر ثابت والصفحة تغيّرت تحته
        x = screenX; y = screenY
      }
      const now = Date.now()
      if (now - last < 1000) return
      if (!exempt() && idle() >= cfg.current.limit) return leave()   // أول لمسة بعد سكون الجهاز لا تُلغي انتهاء المدة
      last = now
      if (now - wrote > 1000) { wrote = now; save(now) }
    }
    const tick = () => {
      if (done) return
      if (exempt()) {   // مستثناة: لا عدّاد فيها ولا في نافذة أخرى مفتوحة معها، وإعادة فتح التطبيق بعدها لا تطلب الدخول
        last = Date.now(); setLeft(null); save(ALWAYS)
        return
      }
      const remain = Math.ceil((cfg.current.limit - idle()) / 1000)
      if (remain <= 0) return leave()
      setLeft(remain <= WARN_SECONDS ? remain : null)
    }
    tick()
    EVENTS.forEach((e) => window.addEventListener(e, mark, { passive: true, capture: true }))
    const id = window.setInterval(tick, 1000)
    document.addEventListener('visibilitychange', tick)
    return () => { window.clearInterval(id); document.removeEventListener('visibilitychange', tick); EVENTS.forEach((e) => window.removeEventListener(e, mark, { capture: true })) }
  }, [signOut])

  if (left == null) return null
  return (
    <div role="alert" className="no-print fixed inset-x-3 bottom-4 z-[100] mx-auto max-w-sm rounded-2xl border border-gold-500 bg-brand-900 p-4 text-center text-cream-50 shadow-xl">
      <div className="font-bold text-gold-300">سيتم تسجيل خروجك بعد {left} ثانية</div>
      <div className="mt-1 text-xs text-cream-200">لعدم وجود نشاط. حرّك الماوس أو المس الشاشة للبقاء داخل النظام.</div>
    </div>
  )
}
