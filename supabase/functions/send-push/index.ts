// Edge Function: send-push — يرسل الإشعار إلى أجهزة المستلمين عبر Firebase Cloud Messaging (HTTP v1)
// يستدعيها محفّز قاعدة البيانات (push_dispatch على notifications) عبر pg_net لكل إشعار جديد.
//
// المتغيرات:
//   SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY  ← تلقائية في Supabase
//   FIREBASE_SERVICE_ACCOUNT                 ← محتوى ملف JSON لحساب الخدمة من Firebase (يُلصق في Edge Function Secrets)
//
// الحماية (verify_jwt = false لأن المستدعي هو قاعدة البيانات):
//   • لا تقبل إلا معرّف إشعار موجود، أُنشئ خلال آخر 10 دقائق، ولم يُرسل بعد.
//   • تعليم pushed_at ذرّي (update … where pushed_at is null) فلا يُرسل الإشعار مرتين مهما تكرر الطلب.
//   • معرّفات الإشعارات UUID عشوائية لا يمكن تخمينها، والمستلمون يُحسبون في قاعدة البيانات لا من الطلب.
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

type ServiceAccount = { project_id: string; client_email: string; private_key: string; token_uri?: string }
type Target = { token: string; platform: 'android' | 'ios' | 'web' }

const json = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } })

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i

/** الصفحة التي يفتحها الإشعار عند الضغط عليه (مطابقة لصفحة الإشعارات في الواجهة) */
function routeFor(table?: string | null, id?: string | null): string {
  if (table && id) {
    switch (table) {
      case 'stock_requests': return `/requests/${id}`
      case 'stock_transfers': return `/transfers/${id}`
      case 'stock_counts': return `/inventory/counts/${id}`
      case 'approval_requests': return '/approvals'
      case 'kiosk_permits': return '/kiosk-permits'
      case 'gift_issues': return '/gifts'
      case 'leave_requests': return '/hr/leaves'
      case 'complaints': return '/hr/complaints'
      case 'account_deletion_requests': return '/users'
    }
  }
  return '/notifications'
}

// ─── رمز الوصول إلى Google (يُحفظ حتى قرب انتهائه) ───
let cached: { token: string; exp: number } | null = null

const b64url = (data: ArrayBuffer | string) => {
  const bytes = typeof data === 'string' ? new TextEncoder().encode(data) : new Uint8Array(data)
  let s = ''
  for (const b of bytes) s += String.fromCharCode(b)
  return btoa(s).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '')
}

async function accessToken(sa: ServiceAccount): Promise<string> {
  const now = Math.floor(Date.now() / 1000)
  if (cached && cached.exp - 60 > now) return cached.token
  const tokenUri = sa.token_uri || 'https://oauth2.googleapis.com/token'
  const header = b64url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }))
  const claims = b64url(JSON.stringify({
    iss: sa.client_email, sub: sa.client_email, aud: tokenUri, iat: now, exp: now + 3600,
    scope: 'https://www.googleapis.com/auth/firebase.messaging',
  }))
  const pem = sa.private_key.replace(/-----[^-]+-----/g, '').replace(/\s+/g, '')
  const der = Uint8Array.from(atob(pem), (c) => c.charCodeAt(0))
  const key = await crypto.subtle.importKey('pkcs8', der, { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' }, false, ['sign'])
  const sig = await crypto.subtle.sign('RSASSA-PKCS1-v1_5', key, new TextEncoder().encode(`${header}.${claims}`))
  const res = await fetch(tokenUri, {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({ grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer', assertion: `${header}.${claims}.${b64url(sig)}` }),
  })
  if (!res.ok) throw new Error(`oauth ${res.status}`)
  const out = await res.json() as { access_token: string; expires_in: number }
  cached = { token: out.access_token, exp: now + (out.expires_in || 3600) }
  return cached.token
}

Deno.serve(async (req) => {
  if (req.method !== 'POST') return json(405, { error: 'method' })

  let id: unknown
  try { id = (await req.json())?.notification_id } catch { return json(400, { error: 'body' }) }
  if (typeof id !== 'string' || !UUID.test(id)) return json(400, { error: 'id' })

  const raw = Deno.env.get('FIREBASE_SERVICE_ACCOUNT')
  if (!raw) return json(200, { skipped: 'not_configured' })
  let sa: ServiceAccount
  try {
    sa = JSON.parse(raw)
    if (!sa.project_id || !sa.client_email || !sa.private_key) throw new Error()
  } catch {
    console.error('FIREBASE_SERVICE_ACCOUNT is not valid JSON')
    return json(200, { skipped: 'bad_config' })
  }

  const db = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!, { auth: { persistSession: false } })

  // تعليم ذرّي: يمر طلب واحد فقط لكل إشعار حديث
  const since = new Date(Date.now() - 10 * 60 * 1000).toISOString()
  const { data: n, error: nErr } = await db.from('notifications')
    .update({ pushed_at: new Date().toISOString() })
    .eq('id', id).is('pushed_at', null).gt('created_at', since)
    .select('id,type,title,body,ref_table,ref_id,priority').maybeSingle()
  if (nErr) { console.error('claim failed', nErr.message); return json(500, { error: 'db' }) }
  if (!n) return json(200, { skipped: 'not_eligible' })

  const { data: targets, error: tErr } = await db.rpc('internal_push_targets', { p_notification: n.id })
  if (tErr) { console.error('targets failed', tErr.message); return json(500, { error: 'db' }) }
  const list = (targets ?? []) as Target[]
  if (!list.length) return json(200, { sent: 0 })

  let token: string
  try { token = await accessToken(sa) } catch (e) {
    console.error('google auth failed (check FIREBASE_SERVICE_ACCOUNT)', (e as Error).message)
    return json(500, { error: 'auth' })
  }
  const important = n.priority === 'important' || n.type === 'security'
  const title = String(n.title ?? 'هاشم للطيب').slice(0, 200)
  const body = String(n.body ?? '').slice(0, 1000)
  const url = routeFor(n.ref_table, n.ref_id)
  const data: Record<string, string> = {
    notification_id: n.id, type: String(n.type ?? ''), url,
    ref_table: String(n.ref_table ?? ''), ref_id: String(n.ref_id ?? ''),
  }

  const message = (t: Target) => {
    if (t.platform === 'web') {
      // الويب: رسالة بيانات يعرضها عامل الخدمة sw.js بنفسه (يتحكم في الأيقونة والصفحة المفتوحة)
      return { token: t.token, data: { ...data, title, body }, webpush: { headers: { Urgency: important ? 'high' : 'normal', TTL: '86400' } } }
    }
    if (t.platform === 'ios') {
      return {
        token: t.token, notification: { title, body }, data,
        apns: { headers: { 'apns-priority': '10' }, payload: { aps: { sound: 'default', 'thread-id': String(n.type ?? 'general') } } },
      }
    }
    return {
      token: t.token, notification: { title, body }, data,
      android: {
        priority: 'high', ttl: '86400s',
        notification: { channel_id: important ? 'hashim_important' : 'hashim_default', icon: 'ic_stat_notify', color: '#7A5230', sound: 'default', tag: n.id },
      },
    }
  }

  const endpoint = `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`
  const dead: string[] = []
  let sent = 0
  await Promise.all(list.map(async (t) => {
    try {
      const res = await fetch(endpoint, {
        method: 'POST',
        headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
        body: JSON.stringify({ message: message(t) }),
      })
      if (res.ok) { sent++; return }
      const err = await res.json().catch(() => ({})) as { error?: { status?: string; details?: { errorCode?: string }[] } }
      const code = err.error?.details?.find((d) => d.errorCode)?.errorCode ?? err.error?.status
      // فقط الرموز التي أكدت Firebase أنها لم تعد صالحة (لا نحذف عند أخطاء أخرى)
      if (code === 'UNREGISTERED' || (res.status === 404 && code === 'NOT_FOUND')) dead.push(t.token)
      else console.warn('fcm', res.status, code)
    } catch (e) { console.warn('fcm fetch', (e as Error).message) }
  }))

  // أجهزة حُذف منها التطبيق أو انتهت رموزها
  if (dead.length) await db.from('push_tokens').delete().in('token', dead)
  return json(200, { sent, removed: dead.length })
})
