// Edge Function: إدارة حسابات المستخدمين (إعداد أول مدير / إنشاء / إعادة تعيين كلمة المرور / إيقاف)
// تحتاج مفتاح service_role لذلك لا تعمل من الواجهة مباشرة.
// النشر:  supabase functions deploy manage-user
// المتغيرات (تُضاف تلقائياً في Supabase): SUPABASE_URL, SUPABASE_ANON_KEY, SUPABASE_SERVICE_ROLE_KEY
// اختياري: ALLOWED_ORIGINS = قائمة نطاقات مفصولة بفواصل (مثل https://erp.example.com) — بدونها يُقبل أي نطاق.
//
// Patch 36 (فحص أمني 2026-12-19):
//  - لا يستطيع غير مدير النظام إنشاء حساب بدور مدير النظام، ولا تغيير كلمة مروره، ولا إيقافه.
//  - كل عملية تُسجَّل في audit_logs باسم المستخدم الذي نفّذها.
//  - كلمة المرور الجديدة 10 أحرف على الأقل.
//  - الأخطاء الداخلية لا تُعاد للمستدعي.
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const MIN_PASSWORD = 10
const BUILTIN_ORIGINS = ['app://hashim', 'https://localhost', 'capacitor://localhost', 'http://localhost:5173']
const allowed = (Deno.env.get('ALLOWED_ORIGINS') ?? '').split(',').map((s) => s.trim()).filter(Boolean)

function corsFor(req: Request) {
  const origin = req.headers.get('Origin') ?? ''
  const allow = allowed.length === 0 ? '*' : ([...allowed, ...BUILTIN_ORIGINS].includes(origin) ? origin : allowed[0])
  return {
    'Access-Control-Allow-Origin': allow,
    'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type, x-device-id',
    'Vary': 'Origin',
  }
}

Deno.serve(async (req) => {
  const cors = corsFor(req)
  const json = (b: unknown, status = 200) =>
    new Response(JSON.stringify(b), { status, headers: { ...cors, 'Content-Type': 'application/json' } })
  const fail = (e: unknown) => { console.error('manage-user error:', e); return json({ error: 'حدث خطأ داخلي، حاول مرة أخرى' }, 500) }

  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors })
  if (req.method !== 'POST') return json({ error: 'طريقة غير مسموحة' }, 405)

  const url = Deno.env.get('SUPABASE_URL')!
  const admin = createClient(url, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!)
  const caller = createClient(url, Deno.env.get('SUPABASE_ANON_KEY')!, {
    global: { headers: { Authorization: req.headers.get('Authorization') ?? '', 'x-device-id': req.headers.get('x-device-id') ?? '' } },
  })

  const body = await req.json().catch(() => ({}))
  const action: string = body.action
  const weak = (p: unknown) => typeof p !== 'string' || p.length < MIN_PASSWORD

  const superRoleId = async () =>
    (await admin.from('roles').select('id').eq('code', 'super_admin').maybeSingle()).data?.id as string | undefined

  // 0) الإعداد الأول: إنشاء أول مدير للنظام (يعمل فقط والجدول profiles فارغ)
  if (action === 'bootstrap') {
    try {
      const { count } = await admin.from('profiles').select('id', { count: 'exact', head: true })
      if ((count ?? 0) > 0) return json({ error: 'تم إعداد النظام مسبقاً' }, 403)
      const { username, password, full_name } = body
      if (!username || weak(password) || !full_name)
        return json({ error: `أدخل الاسم واسم المستخدم وكلمة مرور (${MIN_PASSWORD} أحرف على الأقل)` }, 400)

      const { data: role } = await admin.from('roles').select('id').eq('code', 'super_admin').maybeSingle()
      const { data: branch } = await admin.from('branches').select('id').eq('type', 'main_warehouse').maybeSingle()
      if (!role || !branch) return json({ error: 'قاعدة البيانات غير مهيأة: شغّل ملفات SQL أولاً' }, 400)

      const uname = String(username).trim().toLowerCase()
      const { data: created, error } = await admin.auth.admin.createUser({ email: `${uname}@hashim.local`, password, email_confirm: true })
      if (error || !created.user) return json({ error: 'تعذر إنشاء الحساب' }, 400)
      const { error: pErr } = await admin.from('profiles').insert({
        id: created.user.id, username: uname, full_name, role_id: role.id, branch_id: branch.id, is_active: true,
      })
      if (pErr) {
        await admin.auth.admin.deleteUser(created.user.id)
        // سباق: أنشأ طلب آخر المدير الأول في نفس اللحظة
        return json({ error: 'تعذر إكمال الإعداد (ربما تم الإعداد مسبقاً)' }, 409)
      }
      // إن سبق طلب آخر هذا الطلب، يبقى حساب واحد فقط بدور مدير النظام
      const { data: first } = await admin.from('profiles').select('id').eq('role_id', role.id)
        .order('created_at', { ascending: true }).order('id', { ascending: true }).limit(1).maybeSingle()
      if (first && first.id !== created.user.id) {
        await admin.from('profiles').delete().eq('id', created.user.id)
        await admin.auth.admin.deleteUser(created.user.id)
        return json({ error: 'تم إعداد النظام مسبقاً' }, 409)
      }
      return json({ ok: true })
    } catch (e) {
      return fail(e)
    }
  }

  // 1) التحقق من هوية المستدعي وصلاحيته (نفس دالة RLS في قاعدة البيانات)
  const { data: u } = await caller.auth.getUser()
  if (!u.user) return json({ error: 'غير مصرح' }, 401)

  const need = action === 'create' ? 'create' : 'update'
  const { data: ok } = await caller.rpc('has_permission', { p_module: 'users', p_action: need })
  if (!ok) return json({ error: 'ليست لديك صلاحية على المستخدمين' }, 403)
  const { data: callerIsSuper } = await caller.rpc('is_super_admin')

  // سجل التدقيق باسم المستدعي (العمليات هنا تتم بمفتاح الخدمة فلا تظهر هويته تلقائياً)
  const { data: me } = await admin.from('profiles').select('full_name, branch_id, roles(code)').eq('id', u.user.id).maybeSingle()
  const audit = (act: string, target: string | null, summary: string, data: Record<string, unknown> = {}) =>
    admin.from('audit_logs').insert({
      user_id: u.user!.id, user_name: me?.full_name ?? null, role_code: (me as any)?.roles?.code ?? null,
      branch_id: me?.branch_id ?? null, module: 'users', action: act, table_name: 'auth.users', record_id: target,
      new_data: data, ip_address: req.headers.get('x-forwarded-for')?.split(',')[0].trim() || null,
      device_id: req.headers.get('x-device-id')?.slice(0, 80) || null, user_agent: req.headers.get('user-agent')?.slice(0, 300) || null,
      summary: summary.slice(0, 300),
    }).then(({ error }) => { if (error) console.error('audit insert failed:', error.message) })

  // يمنع غير مدير النظام من المساس بحساب مدير النظام
  const targetIsSuper = async (userId: string) => {
    const sid = await superRoleId()
    const { data } = await admin.from('profiles').select('role_id').eq('id', userId).maybeSingle()
    return !!sid && data?.role_id === sid
  }

  try {
    if (action === 'create') {
      const { username, password, full_name, role_id, branch_id, employee_id, phone, email } = body
      if (!username || weak(password) || !full_name || !role_id || !branch_id)
        return json({ error: `بيانات ناقصة (اسم المستخدم، كلمة المرور ${MIN_PASSWORD}+، الاسم، الدور، الفرع)` }, 400)
      if (!callerIsSuper && role_id === await superRoleId())
        return json({ error: 'لا يمنح دور مدير النظام إلا مدير النظام' }, 403)

      const uname = String(username).trim().toLowerCase()
      const mail = (email as string | undefined)?.trim() || `${uname}@hashim.local`
      const { data: created, error } = await admin.auth.admin.createUser({ email: mail, password, email_confirm: true })
      if (error || !created.user) return json({ error: error?.message?.includes('already') ? 'اسم المستخدم أو البريد مستخدم مسبقاً' : 'تعذر إنشاء الحساب' }, 400)

      const { error: pErr } = await admin.from('profiles').insert({
        id: created.user.id, username: uname, full_name, role_id, branch_id,
        employee_id: employee_id || null, phone: phone || null, is_active: true,
      })
      if (pErr) {
        await admin.auth.admin.deleteUser(created.user.id) // تراجع كامل
        console.error('profile insert failed:', pErr.message)
        return json({ error: pErr.code === '23505' ? 'اسم المستخدم مستخدم مسبقاً' : 'تعذر حفظ بيانات المستخدم' }, 400)
      }
      await audit('create', created.user.id, `إنشاء مستخدم ${uname}`, { username: uname, role_id, branch_id })
      return json({ ok: true, id: created.user.id })
    }

    if (action === 'reset_password') {
      const { user_id, password } = body
      if (!user_id || weak(password)) return json({ error: `كلمة المرور ${MIN_PASSWORD} أحرف على الأقل` }, 400)
      if (!callerIsSuper && await targetIsSuper(user_id))
        return json({ error: 'لا يغيّر كلمة مرور مدير النظام إلا مدير النظام' }, 403)
      const { error } = await admin.auth.admin.updateUserById(user_id, { password })
      if (error) { console.error('reset failed:', error.message); return json({ error: 'تعذر تغيير كلمة المرور' }, 400) }
      await audit('reset_password', user_id, 'إعادة تعيين كلمة مرور مستخدم')
      return json({ ok: true })
    }

    if (action === 'set_active') {
      const { user_id, active } = body
      if (!user_id) return json({ error: 'بيانات ناقصة' }, 400)
      if (user_id === u.user.id) return json({ error: 'لا يمكنك إيقاف حسابك' }, 400)
      if (!callerIsSuper && await targetIsSuper(user_id))
        return json({ error: 'لا يوقف حساب مدير النظام إلا مدير النظام' }, 403)
      const { error } = await admin.from('profiles').update({ is_active: !!active }).eq('id', user_id)
      if (error) { console.error('set_active failed:', error.message); return json({ error: 'تعذر تحديث الحالة' }, 400) }
      // منع الدخول فعلياً عند الإيقاف
      await admin.auth.admin.updateUserById(user_id, { ban_duration: active ? 'none' : '876000h' })
      await audit(active ? 'activate' : 'deactivate', user_id, active ? 'تفعيل حساب مستخدم' : 'إيقاف حساب مستخدم')
      return json({ ok: true })
    }

    return json({ error: 'إجراء غير معروف' }, 400)
  } catch (e) {
    return fail(e)
  }
})
