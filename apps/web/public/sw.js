/* عامل الخدمة: يجعل واجهة النظام تُفتح دون اتصال (نقطة البيع).
 * - التنقل: الشبكة أولاً ثم آخر index.html محفوظ.
 * - ملفات /assets (أسماؤها تتغير مع كل نشر): من الذاكرة أولاً ثم الشبكة وتُحفظ.
 * - طلبات Supabase وأي نطاق آخر لا تمر من هنا إطلاقاً (البيانات يديرها التطبيق في IndexedDB). */
const CACHE = 'hashim-shell-v3'

self.addEventListener('install', (e) => {
  e.waitUntil(caches.open(CACHE).then((c) => c.addAll(['/', '/index.html', '/manifest.webmanifest']).catch(() => {})))
  self.skipWaiting()
})

self.addEventListener('activate', (e) => {
  e.waitUntil(caches.keys().then((keys) => Promise.all(keys.filter((k) => k !== CACHE).map((k) => caches.delete(k)))).then(() => self.clients.claim()))
})

self.addEventListener('fetch', (e) => {
  const req = e.request
  if (req.method !== 'GET') return
  const url = new URL(req.url)
  if (url.origin !== self.location.origin) return

  if (req.mode === 'navigate') {
    e.respondWith(
      fetch(req).then((res) => {
        const copy = res.clone()
        caches.open(CACHE).then((c) => c.put('/index.html', copy))
        return res
      }).catch(() => caches.match('/index.html').then((r) => r || caches.match('/')))
    )
    return
  }

  if (url.pathname.startsWith('/assets/') || /\.(woff2?|png|webp|svg|ico|webmanifest)$/.test(url.pathname)) {
    e.respondWith(
      caches.match(req).then((hit) => hit || fetch(req).then((res) => {
        if (res.ok) { const copy = res.clone(); caches.open(CACHE).then((c) => c.put(req, copy)) }
        return res
      }))
    )
  }
})

/* ───── إشعارات تصل والنظام مغلق (Firebase Cloud Messaging — رسائل بيانات) ───── */
const safePath = (u) => (typeof u === 'string' && /^\/[a-z0-9/_-]*$/i.test(u) ? u : '/notifications')

self.addEventListener('push', (e) => {
  let msg = {}
  try { msg = e.data ? e.data.json() : {} } catch { msg = {} }
  const d = msg.data || {}
  const n = msg.notification || {}
  const title = d.title || n.title || 'هاشم للطيب'
  const body = d.body || n.body || ''
  e.waitUntil(
    self.clients.matchAll({ type: 'window', includeUncontrolled: true }).then((list) => {
      // النظام مفتوح وظاهر أمام المستخدم: التنبيه يظهر داخل الواجهة نفسها
      if (list.some((c) => c.visibilityState === 'visible' && c.focused)) return
      return self.registration.showNotification(title, {
        body,
        icon: '/icons/icon-192.png',
        badge: '/icons/badge-72.png',
        dir: 'rtl',
        lang: 'ar',
        tag: d.notification_id || undefined,
        data: { url: safePath(d.url) },
      })
    })
  )
})

self.addEventListener('notificationclick', (e) => {
  e.notification.close()
  const url = safePath(e.notification.data && e.notification.data.url)
  e.waitUntil(
    self.clients.matchAll({ type: 'window', includeUncontrolled: true }).then((list) => {
      const c = list.find((w) => new URL(w.url).origin === self.location.origin)
      if (c) { c.postMessage({ type: 'push-navigate', url }); return c.focus() }
      return self.clients.openWindow('/?push=' + encodeURIComponent(url))
    })
  )
})
