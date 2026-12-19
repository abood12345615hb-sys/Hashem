// إشعارات تصل والتطبيق مغلق (Firebase Cloud Messaging)
//   • Android / iOS: إضافة @capacitor-firebase/messaging (تُفعَّل فقط إن بُني التطبيق مع ملف إعداد Firebase)
//   • الويب (Chrome / Edge / Firefox / Safari للتطبيق المثبّت على iOS): firebase/messaging + عامل الخدمة sw.js
//   • تطبيق ويندوز (Electron): غير مدعوم — تبقى الإشعارات داخل التطبيق كما هي
// كل جهاز يسجّل رمزه في push_tokens بعد الدخول ويحذفه عند الخروج؛ قاعدة البيانات ترسل عند كل إشعار جديد.
import { Capacitor } from '@capacitor/core'
import { supabase } from './supabase'

declare const __PUSH_ANDROID__: boolean
declare const __PUSH_IOS__: boolean

const platform = Capacitor.getPlatform() as 'android' | 'ios' | 'web'
const isElectron = typeof window !== 'undefined' && !!(window as any).hashimDesktop

const webConfig = {
  apiKey: import.meta.env.VITE_FIREBASE_API_KEY,
  authDomain: import.meta.env.VITE_FIREBASE_AUTH_DOMAIN,
  projectId: import.meta.env.VITE_FIREBASE_PROJECT_ID,
  messagingSenderId: import.meta.env.VITE_FIREBASE_MESSAGING_SENDER_ID,
  appId: import.meta.env.VITE_FIREBASE_APP_ID,
}
const vapidKey = import.meta.env.VITE_FIREBASE_VAPID_KEY

/** هل بُنيت هذه النسخة مع إعداد Firebase لمنصتها؟ */
export const pushAvailable = (): boolean => {
  if (platform === 'android') return __PUSH_ANDROID__
  if (platform === 'ios') return __PUSH_IOS__
  if (isElectron) return false
  return !!(webConfig.apiKey && webConfig.projectId && webConfig.appId && webConfig.messagingSenderId && vapidKey)
    && typeof window !== 'undefined' && 'serviceWorker' in navigator && 'PushManager' in window && 'Notification' in window
}

/** iPhone / iPad في Safari دون تثبيت: الإشعارات تعمل فقط بعد «إضافة إلى الشاشة الرئيسية» */
export const needsIosInstall = (): boolean => {
  if (platform !== 'web' || typeof navigator === 'undefined') return false
  const ios = /iPad|iPhone|iPod/.test(navigator.userAgent) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1)
  const standalone = (navigator as any).standalone === true || window.matchMedia?.('(display-mode: standalone)').matches
  return ios && !standalone
}

export type PushState = 'unavailable' | 'ios-install' | 'denied' | 'prompt' | 'granted'

const LS_TOKEN = 'hashim-push-token'
const LS_OFF = 'hashim-push-off' // أوقفها المستخدم بنفسه على هذا الجهاز
const lsGet = (k: string) => { try { return localStorage.getItem(k) } catch { return null } }
const lsSet = (k: string, v: string | null) => { try { v === null ? localStorage.removeItem(k) : localStorage.setItem(k, v) } catch { /* */ } }

export const pushTurnedOff = () => lsGet(LS_OFF) === '1'

// ─── التنقل عند الضغط على الإشعار ───
// قد يصل الضغط قبل أن تُحمَّل الواجهة (فتح التطبيق من الإشعار) فيُحفظ ويُنفّذ عند جاهزية الموجّه
let pendingUrl: string | null = null
const NAV_EVENT = 'hashim:push-navigate'
const safePath = (u: unknown): string | null => (typeof u === 'string' && /^\/[a-z0-9/_-]*$/i.test(u) ? u : null)
function navigateTo(url: unknown) {
  const p = safePath(url) ?? '/notifications'
  pendingUrl = p
  window.dispatchEvent(new CustomEvent(NAV_EVENT, { detail: p }))
}
/** يستدعيها مكوّن داخل الموجّه: يعيد المسار المنتظر (إن وجد) ويشترك في الضغطات القادمة */
export function onPushNavigate(go: (path: string) => void): () => void {
  const take = () => { if (pendingUrl) { const p = pendingUrl; pendingUrl = null; go(p) } }
  take()
  const h = () => take()
  window.addEventListener(NAV_EVENT, h)
  return () => window.removeEventListener(NAV_EVENT, h)
}

// ─── تهيئة المستمعين (مرة واحدة عند تشغيل التطبيق) ───
let listenersReady = false
export async function initPushListeners() {
  if (listenersReady || !pushAvailable()) return
  listenersReady = true
  if (platform === 'web') {
    // عامل الخدمة يرسل رسالة عند الضغط على إشعار والنافذة مفتوحة
    navigator.serviceWorker?.addEventListener('message', (e) => {
      if (e.data?.type === 'push-navigate') navigateTo(e.data.url)
    })
    // فتح النظام من إشعار (نافذة جديدة): المسار في ?push=
    const q = new URLSearchParams(location.search).get('push')
    if (q) {
      navigateTo(q)
      const u = new URL(location.href); u.searchParams.delete('push'); history.replaceState(history.state, '', u)
    }
    return
  }
  const { FirebaseMessaging } = await import('@capacitor-firebase/messaging')
  await FirebaseMessaging.addListener('notificationActionPerformed', (e) => navigateTo((e.notification.data as any)?.url))
  await FirebaseMessaging.addListener('tokenReceived', (e) => { if (e.token) void saveToken(e.token) })
  if (platform === 'android') {
    // قنوات Android: العادية، والمهمة (اعتمادات وتنبيهات أمنية) بأولوية أعلى
    await FirebaseMessaging.createChannel({ id: 'hashim_default', name: 'الإشعارات', importance: 3, visibility: 0, vibration: true }).catch(() => {})
    await FirebaseMessaging.createChannel({ id: 'hashim_important', name: 'إشعارات مهمة', description: 'الاعتمادات والتنبيهات الأمنية', importance: 4, visibility: 0, vibration: true, lights: true }).catch(() => {})
  }
}

// ─── الحالة والإذن ───
export async function getPushState(): Promise<PushState> {
  if (needsIosInstall()) return 'ios-install'
  if (!pushAvailable()) return 'unavailable'
  if (platform === 'web') {
    const { isSupported } = await import('firebase/messaging')
    if (!(await isSupported().catch(() => false))) return 'unavailable'
    const p = Notification.permission
    return p === 'granted' ? 'granted' : p === 'denied' ? 'denied' : 'prompt'
  }
  const { FirebaseMessaging } = await import('@capacitor-firebase/messaging')
  const { receive } = await FirebaseMessaging.checkPermissions()
  return receive === 'granted' ? 'granted' : receive === 'denied' ? 'denied' : 'prompt'
}

let webMessaging: Promise<import('firebase/messaging').Messaging> | null = null
function getWebMessaging() {
  webMessaging ??= (async () => {
    const [{ initializeApp, getApps }, { getMessaging }] = await Promise.all([import('firebase/app'), import('firebase/messaging')])
    const app = getApps()[0] ?? initializeApp(webConfig)
    return getMessaging(app)
  })()
  return webMessaging
}

async function fetchToken(): Promise<string | null> {
  if (platform === 'web') {
    const [{ getToken }, messaging, reg] = await Promise.all([import('firebase/messaging'), getWebMessaging(), navigator.serviceWorker.ready])
    return (await getToken(messaging, { vapidKey, serviceWorkerRegistration: reg })) || null
  }
  const { FirebaseMessaging } = await import('@capacitor-firebase/messaging')
  return (await FirebaseMessaging.getToken()).token || null
}

async function saveToken(token: string) {
  const { data } = await supabase.auth.getSession()
  if (!data.session) return
  const { error } = await supabase.rpc('fn_register_push_token', {
    p_token: token, p_platform: platform, p_user_agent: navigator.userAgent,
  })
  if (!error) lsSet(LS_TOKEN, token)
}

/**
 * يفعّل الإشعارات على هذا الجهاز.
 * ask=true: يطلب الإذن من المستخدم (يجب أن يكون من ضغطة زر على الويب).
 * ask=false: يسجّل الرمز بهدوء فقط إن كان الإذن ممنوحاً مسبقاً.
 */
export async function enablePush(ask: boolean): Promise<PushState> {
  let state = await getPushState()
  if (state === 'unavailable' || state === 'ios-install') return state
  if (!ask && pushTurnedOff()) return state
  if (state === 'prompt' && ask) {
    if (platform === 'web') {
      const r = await Notification.requestPermission()
      state = r === 'granted' ? 'granted' : r === 'denied' ? 'denied' : 'prompt'
    } else {
      const { FirebaseMessaging } = await import('@capacitor-firebase/messaging')
      const { receive } = await FirebaseMessaging.requestPermissions()
      state = receive === 'granted' ? 'granted' : receive === 'denied' ? 'denied' : 'prompt'
    }
  }
  if (state !== 'granted') return state
  lsSet(LS_OFF, null)
  const token = await fetchToken()
  if (token) await saveToken(token)
  return 'granted'
}

/** إيقاف الإشعارات على هذا الجهاز (من الزر) أو عند تسجيل الخروج */
export async function disablePush(byUser: boolean) {
  if (byUser) lsSet(LS_OFF, '1')
  const token = lsGet(LS_TOKEN)
  if (!token) return
  lsSet(LS_TOKEN, null)
  try { await supabase.rpc('fn_unregister_push_token', { p_token: token }) } catch { /* دون اتصال: يُحذف لاحقاً عند انتهاء صلاحيته */ }
  if (byUser) {
    try {
      if (platform === 'web') {
        const [{ deleteToken }, messaging] = await Promise.all([import('firebase/messaging'), getWebMessaging()])
        await deleteToken(messaging)
      } else {
        const { FirebaseMessaging } = await import('@capacitor-firebase/messaging')
        await FirebaseMessaging.deleteToken()
      }
    } catch { /* */ }
  }
}

/** بعد الدخول: Android / iOS يطلب الإذن تلقائياً أول مرة، والويب يسجّل بهدوء إن كان الإذن ممنوحاً */
export async function syncPushAfterLogin() {
  try {
    await initPushListeners()
    if (!pushAvailable() || pushTurnedOff()) return
    await enablePush(platform !== 'web')
  } catch (e) {
    console.warn('push', (e as Error).message)
  }
}
