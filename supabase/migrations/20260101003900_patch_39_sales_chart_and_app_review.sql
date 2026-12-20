-- ═══════════════════════════════════════════════════════════════════════════
-- Patch 39
--   1) صلاحية «حركة المبيعات» في لوحة التحكم (sales_chart:view)
--      افتراضياً: مدير النظام (دائماً) + الإدارة الرئيسية + مدير الفرع، ويمكن منحها لمستخدم بعينه من شاشة الصلاحيات
--   2) طلب حذف الحساب من داخل التطبيق (متطلب Apple 5.1.1(v)) — يصل إشعاراً لمدير النظام ويُسجَّل
--   3) استثناء حسابات محددة من «اعتماد الأجهزة الجديدة» (مثل حساب مراجعة Apple) — مدير النظام فقط
-- ═══════════════════════════════════════════════════════════════════════════

-- ─── 1) حركة المبيعات ───
insert into public.permissions (module, action)
select 'sales_chart', 'view'
 where not exists (select 1 from public.permissions where module = 'sales_chart' and action = 'view');

insert into public.role_permissions (role_id, permission_id)
select r.id, p.id
  from public.roles r
  join public.permissions p on p.module = 'sales_chart' and p.action = 'view'
 where r.code in ('head_office', 'branch_manager')
   and not exists (select 1 from public.role_permissions x where x.role_id = r.id and x.permission_id = p.id);

-- ─── 2) طلب حذف الحساب ───
create table if not exists public.account_deletion_requests (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references public.profiles(id) on delete cascade,
  reason      text check (reason is null or length(reason) <= 500),
  status      text not null default 'pending' check (status in ('pending', 'done', 'rejected')),
  created_at  timestamptz not null default now(),
  handled_by  uuid references public.profiles(id) on delete set null,
  handled_at  timestamptz
);
create index if not exists account_deletion_requests_user_idx on public.account_deletion_requests (user_id, created_at desc);
alter table public.account_deletion_requests enable row level security;
drop policy if exists sel on public.account_deletion_requests;
create policy sel on public.account_deletion_requests for select to authenticated
  using (user_id = (select auth.uid()) or public.is_super_admin());
revoke insert, update, delete, truncate on public.account_deletion_requests from anon, authenticated;

create or replace function public.fn_request_account_deletion(p_reason text default null)
returns uuid language plpgsql security definer set search_path = public as $$
declare v_uid uuid := auth.uid(); v_id uuid; v_name text;
begin
  if v_uid is null then raise exception 'NOT_AUTHENTICATED'; end if;
  -- طلب واحد مفتوح لكل مستخدم
  select id into v_id from public.account_deletion_requests where user_id = v_uid and status = 'pending';
  if v_id is not null then return v_id; end if;

  insert into public.account_deletion_requests (user_id, reason)
  values (v_uid, nullif(left(btrim(coalesce(p_reason, '')), 500), ''))
  returning id into v_id;

  select full_name into v_name from public.profiles where id = v_uid;
  insert into public.notifications (role_id, type, title, body, ref_table, ref_id, priority)
  select r.id, 'account_deletion', 'طلب حذف حساب', coalesce(v_name, 'مستخدم') || coalesce(' — ' || nullif(btrim(p_reason), ''), ''),
         'account_deletion_requests', v_id, 'important'
    from public.roles r where r.code = 'super_admin';

  perform public.internal_audit('users', 'deletion_request', 'account_deletion_requests', v_id, null,
    jsonb_build_object('user_id', v_uid), 'طلب حذف حساب');
  return v_id;
end $$;
revoke all on function public.fn_request_account_deletion(text) from public, anon;
grant execute on function public.fn_request_account_deletion(text) to authenticated;

-- ─── 3) استثناء حسابات من اعتماد الأجهزة ───
-- القيمة: {"value": ["<user uuid>", ...]} في settings بالمفتاح security.device_exempt_users
create or replace function public.internal_device_exempt()
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce((
    select (s.value -> 'value') ? auth.uid()::text
      from public.settings s where s.key = 'security.device_exempt_users' and s.branch_id is null), false)
$$;
revoke all on function public.internal_device_exempt() from public, anon, authenticated;

create or replace function public.internal_device_ok()
returns boolean language sql stable security definer set search_path = public as $$
  select case
    when auth.uid() is null then true
    when exists (select 1 from public.user_devices d where d.user_id = auth.uid()
                  and d.device_id = public.internal_request_header('x-device-id') and d.status = 'blocked') then false
    when public.is_super_admin() then true
    when public.internal_device_policy() <> 'approve' then true
    when public.internal_device_exempt() then true
    else exists (select 1 from public.user_devices d where d.user_id = auth.uid()
                  and d.device_id = public.internal_request_header('x-device-id') and d.status = 'trusted')
  end
$$;

-- تعديل قائمة المستثنين لمدير النظام فقط
create or replace function public.fn_set_device_exempt_users(p_ids uuid[])
returns void language plpgsql security definer set search_path = public as $$
declare v_val jsonb;
begin
  if not public.is_super_admin() then raise exception 'FORBIDDEN'; end if;
  if cardinality(coalesce(p_ids, '{}')) > 20 then raise exception 'BROADCAST_INVALID'; end if;
  select coalesce(jsonb_agg(distinct p.id::text), '[]'::jsonb) into v_val
    from public.profiles p where p.id = any (coalesce(p_ids, '{}'));
  update public.settings set value = jsonb_build_object('value', v_val), updated_at = now()
   where key = 'security.device_exempt_users' and branch_id is null;
  if not found then
    insert into public.settings (key, value, branch_id) values ('security.device_exempt_users', jsonb_build_object('value', v_val), null);
  end if;
  perform public.internal_audit('security', 'device_exempt', 'settings', null, null,
    jsonb_build_object('users', v_val), 'تعديل الحسابات المستثناة من اعتماد الأجهزة');
end $$;
revoke all on function public.fn_set_device_exempt_users(uuid[]) from public, anon;
grant execute on function public.fn_set_device_exempt_users(uuid[]) to authenticated;

-- لا يعدّل قائمة المستثنين مباشرةً في settings إلا مدير النظام (حتى من يملك صلاحية تعديل الإعدادات)
create or replace function public.trg_settings_device_exempt_guard()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is not null and not public.is_super_admin()
     and (coalesce(new.key, '') = 'security.device_exempt_users' or coalesce(old.key, '') = 'security.device_exempt_users') then
    raise exception 'FORBIDDEN';
  end if;
  return coalesce(new, old);
end $$;
revoke all on function public.trg_settings_device_exempt_guard() from public, anon, authenticated;
drop trigger if exists device_exempt_guard on public.settings;
create trigger device_exempt_guard before insert or update or delete on public.settings
  for each row execute function public.trg_settings_device_exempt_guard();

-- مدير النظام يعلّم طلب الحذف كمنفّذ أو مرفوض
create or replace function public.fn_handle_account_deletion(p_id uuid, p_status text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_super_admin() then raise exception 'FORBIDDEN'; end if;
  if p_status not in ('done', 'rejected') then raise exception 'BROADCAST_INVALID'; end if;
  update public.account_deletion_requests set status = p_status, handled_by = auth.uid(), handled_at = now()
   where id = p_id and status = 'pending';
  if not found then raise exception 'NOT_FOUND'; end if;
  perform public.internal_audit('users', 'deletion_' || p_status, 'account_deletion_requests', p_id, null, null, 'معالجة طلب حذف حساب');
end $$;
revoke all on function public.fn_handle_account_deletion(uuid, text) from public, anon;
grant execute on function public.fn_handle_account_deletion(uuid, text) to authenticated;
