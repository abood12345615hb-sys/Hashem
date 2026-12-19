import React from 'react'
import ReactDOM from 'react-dom/client'
import { Providers } from '@/app/providers'
import AppRouter from '@/app/router'
import { EnvMissing } from '@/app/EnvMissing'
import { ErrorBoundary } from '@/app/ErrorBoundary'
import { envReady } from '@/lib/env'
import { isNative } from '@/lib/platform'
import { initI18n } from '@/lib/i18n'
import { startDigitNormalizer } from '@/lib/digits'
import '@/lib/pwaInstall' // يلتقط حدث beforeinstallprompt قبل تحميل الواجهة
// الخط IBM Plex Sans Arabic مضمّن محلياً (يعمل بدون إنترنت في تطبيقات الجوال)
import '@fontsource/ibm-plex-sans-arabic/arabic-400.css'
import '@fontsource/ibm-plex-sans-arabic/latin-400.css'
import '@fontsource/ibm-plex-sans-arabic/arabic-500.css'
import '@fontsource/ibm-plex-sans-arabic/latin-500.css'
import '@fontsource/ibm-plex-sans-arabic/arabic-600.css'
import '@fontsource/ibm-plex-sans-arabic/latin-600.css'
import '@fontsource/ibm-plex-sans-arabic/arabic-700.css'
import '@fontsource/ibm-plex-sans-arabic/latin-700.css'
import '@/styles/index.css'
import { initTheme } from '@/store/theme.store'

// بعد نشر نسخة جديدة تختفي ملفات الصفحات القديمة: نعيد التحميل مرة واحدة تلقائياً بدل الشاشة البيضاء
window.addEventListener('vite:preloadError', (e) => {
  e.preventDefault()
  if (!sessionStorage.getItem('chunk-reloaded')) {
    sessionStorage.setItem('chunk-reloaded', '1')
    location.reload()
  }
})

// الواجهة الإنجليزية: نحمّل القاموس ونضبط الاتجاه قبل العرض حتى لا تظهر العربية لحظة
function mount() {
  initTheme()
  startDigitNormalizer()
ReactDOM.createRoot(document.getElementById('root')!).render(
  <React.StrictMode>
    <ErrorBoundary>
      {envReady ? (
        <Providers>
          <AppRouter />
        </Providers>
      ) : (
        <EnvMissing />
      )}
    </ErrorBoundary>
  </React.StrictMode>,
)
;(window as any).__APP_MOUNTED__ = true
}
initI18n().catch(() => {}).finally(mount)

// عامل الخدمة للويب فقط (تطبيقا الجوال وسطح المكتب يحملان ملفاتهما داخلياً)
if ('serviceWorker' in navigator && import.meta.env.PROD && !isNative() && !(window as any).hashimDesktop) {
  window.addEventListener('load', () => { navigator.serviceWorker.register('/sw.js').catch(() => {}) })
}

// الضغط على إشعار فتح التطبيق: يُلتقط مبكراً ثم يُفتح المسار بعد الدخول
import('./lib/push').then((m) => m.initPushListeners()).catch(() => {})
