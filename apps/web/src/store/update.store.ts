import { create } from 'zustand'
import { supabase } from '@/lib/supabase'
import { devicePlatform, getDeviceId } from '@/lib/device'
import { DOWNLOADS } from '@/lib/downloads'
import { t } from '@/lib/i18n'

declare const __APP_VERSION__: string
/** نسخة هذا البناء (من package.json) */
export const APP_VERSION = __APP_VERSION__

const kind = devicePlatform()
/** التطبيقات المثبّتة فقط تحتاج تحديثاً يدوياً؛ الموقع يتحدث وحده مع كل نشر */
const installable = kind === 'windows-app' || kind === 'android-app'

const parts = (v: string) => v.split('.').map((n) => parseInt(n, 10) || 0)
export function isOlder(current: string, latest: string | null): boolean {
  if (!latest) return false
  const a = parts(current), b = parts(latest)
  for (let i = 0; i < 3; i++) if ((a[i] ?? 0) !== (b[i] ?? 0)) return (a[i] ?? 0) < (b[i] ?? 0)
  return false
}

/** ملف التحديث المناسب لهذا الجهاز (الأجهزة القديمة 32-bit تأخذ نسخة armv7) */
export const updateUrl = (): string => {
  if (kind === 'windows-app') return DOWNLOADS.windows
  return /armv7|armv8l/i.test(navigator.platform) ? DOWNLOADS.androidOld : DOWNLOADS.android
}

const LS_LATER = 'hashim-update-later' // «لاحقاً»: يختفي الشريط يوماً واحداً لهذا الإصدار
const LS_NOTIFIED = 'hashim-update-notified'
const get = (k: string) => { try { return localStorage.getItem(k) } catch { return null } }
const put = (k: string, v: string) => { try { localStorage.setItem(k, v) } catch { /* التخزين غير متاح */ } }
const isSnoozed = (latest: string | null) => {
  const [v, until] = (get(LS_LATER) ?? '').split('|')
  return v === latest && Number(until) > Date.now()
}

interface UpdateState {
  latest: string | null
  /** هذا تطبيق مثبّت ونسخته أقدم من آخر إصدار */
  available: boolean
  snoozed: boolean
  checkedAt: number
  check: () => Promise<void>
  later: () => void
}

export const useUpdate = create<UpdateState>((set, state) => ({
  latest: null, available: false, snoozed: false, checkedAt: 0,
  check: async () => {
    set({ checkedAt: Date.now() })
    const { data, error } = await supabase.rpc('fn_app_version_check', { p_device_id: getDeviceId(), p_version: APP_VERSION })
    if (error) return // دون اتصال: يُعاد الفحص لاحقاً
    const latest = (data?.latest as string | null) ?? null
    const available = installable && isOlder(APP_VERSION, latest)
    set({ latest, available, snoozed: isSnoozed(latest) })
    // Windows: لا تصله إشعارات Firebase، فيظهر إشعار النظام من التطبيق نفسه (مرة لكل إصدار)
    if (available && kind === 'windows-app' && latest && get(LS_NOTIFIED) !== latest) {
      put(LS_NOTIFIED, latest)
      try {
        const n = new Notification(t('يتوفر تحديث جديد للتطبيق'), { body: latest, icon: '/icons/icon-192.png' })
        n.onclick = () => window.open(updateUrl(), '_blank')
      } catch { /* الإشعارات غير متاحة */ }
    }
  },
  later: () => {
    const latest = state().latest
    if (latest) put(LS_LATER, `${latest}|${Date.now() + 24 * 3600_000}`)
    set({ snoozed: true })
  },
}))
