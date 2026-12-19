/**
 * روابط تنزيل نسخ التطبيق — تشير دائماً إلى آخر إصدار منشور في GitHub Releases.
 * الرابط ينزّل الملف مباشرة (لا تُفتح صفحة GitHub)، ويُحدَّث تلقائياً مع كل إصدار جديد
 * لأن سير العمل يرفع الملفات بأسماء ثابتة (انظر .github/workflows/build-apps.yml).
 * للمشاركة مع العملاء يوجد أيضاً: <الموقع>/download/windows و /download/android و /download/android-old (vercel.json)
 */
const BASE = 'https://github.com/abood12345615hb-sys/Hashem/releases/latest/download'

export const DOWNLOADS = {
  windows: `${BASE}/HashimERP-Setup.exe`,
  android: `${BASE}/HashimERP-arm64.apk`,
  androidOld: `${BASE}/HashimERP-armv7.apk`,
} as const

export type DevicePlatform = 'windows' | 'android' | 'ios' | 'other'

export function devicePlatform(): DevicePlatform {
  const ua = typeof navigator !== 'undefined' ? navigator.userAgent : ''
  if (/android/i.test(ua)) return 'android'
  if (/iphone|ipad|ipod/i.test(ua) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1)) return 'ios'
  if (/windows/i.test(ua)) return 'windows'
  return 'other'
}
