-- ═══════════════════════════════════════════════════════════════════════════
-- Patch 36 — إصلاحات الفحص الأمني (2026-12-19)
--   H1  منع تصعيد الصلاحيات إلى مدير النظام (profiles / roles / role_permissions)
--   H2  تقييد مخزن المرفقات حسب صلاحية القسم
--   M2  الإشعارات: لا يُعدَّل إلا عمود is_read
--   L2  سحب تنفيذ دوال SECURITY DEFINER غير اللازمة من anon
--   L5  قراءة إعدادات وسياسات فصل المهام للمخوّلين فقط
--   L6  نقل pg_trgm إلى مخطط extensions
-- ملاحظة: الخدمات الداخلية (service_role / auth.uid() فارغ) لا تمر بهذه الفحوص،
--         ودالة manage-user تتحقق بنفسها (انظر supabase/functions/manage-user).
-- ═══════════════════════════════════════════════════════════════════════════

-- ─── مساعد: معرّف دور مدير النظام ───
create or replace function public.internal_super_role_id()
returns uuid language sql stable security definer set search_path = public as $$
  select id from public.roles where code = 'super_admin' limit 1
$$;
revoke all on function public.internal_super_role_id() from public, anon, authenticated;

-- ═══════════ H1-a: حماية profiles ═══════════
create or replace function public.trg_profiles_guard()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_uid uuid := auth.uid(); v_super uuid := public.internal_super_role_id();
begin
  if v_uid is null or public.is_super_admin() then return new; end if;

  if tg_op = 'INSERT' then
    if new.role_id = v_super then raise exception 'SUPER_ADMIN_LOCKED: لا يمنح دور مدير النظام إلا مدير النظام'; end if;
    return new;
  end if;

  -- حساب مدير النظام لا يعدّله غيره
  if old.role_id = v_super then raise exception 'SUPER_ADMIN_LOCKED: لا يعدّل حساب مدير النظام إلا مدير النظام'; end if;
  if new.role_id = v_super then raise exception 'SUPER_ADMIN_LOCKED: لا يمنح دور مدير النظام إلا مدير النظام'; end if;
  -- لا أحد يغيّر دوره أو فرعه أو حالة حسابه بنفسه
  if old.id = v_uid and (new.role_id is distinct from old.role_id
                         or new.is_active is distinct from old.is_active
                         or new.branch_id is distinct from old.branch_id) then
    raise exception 'CANNOT_EDIT_SELF: لا يمكنك تغيير دورك أو فرعك أو حالة حسابك';
  end if;
  return new;
end $$;

drop trigger if exists profiles_guard on public.profiles;
create trigger profiles_guard before insert or update on public.profiles
  for each row execute function public.trg_profiles_guard();

-- ═══════════ H1-b: حماية roles ═══════════
create or replace function public.trg_roles_guard()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_uid uuid := auth.uid(); v_mine uuid;
begin
  if v_uid is null or public.is_super_admin() then return coalesce(new, old); end if;
  select role_id into v_mine from public.profiles where id = v_uid;

  if tg_op = 'INSERT' then
    if new.code = 'super_admin' then raise exception 'SUPER_ADMIN_LOCKED'; end if;
    return new;
  end if;
  if old.code = 'super_admin' then raise exception 'SUPER_ADMIN_LOCKED: دور مدير النظام محمي'; end if;
  if old.id = v_mine then raise exception 'CANNOT_EDIT_SELF: لا يمكنك تعديل دورك'; end if;
  if tg_op = 'UPDATE' and new.code is distinct from old.code then
    raise exception 'ROLE_CODE_LOCKED: رمز الدور لا يغيّره إلا مدير النظام';
  end if;
  return coalesce(new, old);
end $$;

drop trigger if exists roles_guard on public.roles;
create trigger roles_guard before insert or update or delete on public.roles
  for each row execute function public.trg_roles_guard();

-- ═══════════ H1-c: حماية role_permissions ═══════════
create or replace function public.trg_role_permissions_guard()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_uid uuid := auth.uid(); v_mine uuid; v_super uuid; m text; a text;
begin
  if v_uid is null or public.is_super_admin() then return coalesce(new, old); end if;
  select role_id into v_mine from public.profiles where id = v_uid;
  v_super := public.internal_super_role_id();

  if tg_op in ('UPDATE', 'DELETE') and (old.role_id = v_super or old.role_id = v_mine) then
    raise exception 'ROLE_PERMISSIONS_LOCKED: لا يمكنك تعديل صلاحيات دورك أو دور مدير النظام';
  end if;
  if tg_op in ('INSERT', 'UPDATE') and (new.role_id = v_super or new.role_id = v_mine) then
    raise exception 'ROLE_PERMISSIONS_LOCKED: لا يمكنك تعديل صلاحيات دورك أو دور مدير النظام';
  end if;

  if tg_op <> 'DELETE' then
    select module, action into m, a from public.permissions where id = new.permission_id;
    if not public.has_permission(m, a) then raise exception 'CANNOT_GRANT_UNOWNED: لا يمكنك منح صلاحية لا تملكها (%:%)', m, a; end if;
  end if;
  return coalesce(new, old);
end $$;

drop trigger if exists role_permissions_guard on public.role_permissions;
create trigger role_permissions_guard before insert or update or delete on public.role_permissions
  for each row execute function public.trg_role_permissions_guard();

-- ═══════════ H2: مخزن المرفقات حسب صلاحية القسم ═══════════
-- المسار = <قسم أو نوع مستند>/... : settlements, income, expenses أو اسم جدول المستند
create or replace function public.internal_attachment_module(p_path text)
returns text language sql immutable set search_path = public as $$
  select case split_part(p_path, '/', 1)
    when 'settlements' then 'branch_accounts'
    when 'income' then 'income'
    else public.internal_entity_module(split_part(p_path, '/', 1)) end
$$;
grant execute on function public.internal_attachment_module(text) to authenticated;

drop policy if exists attachments_all on storage.objects;
drop policy if exists attachments_read on storage.objects;
drop policy if exists attachments_insert on storage.objects;
drop policy if exists attachments_update on storage.objects;
drop policy if exists attachments_delete on storage.objects;

create policy attachments_read on storage.objects for select to authenticated
  using (bucket_id = 'attachments' and public.has_permission(public.internal_attachment_module(name), 'view'));
create policy attachments_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'attachments' and public.has_permission(public.internal_attachment_module(name), 'view'));
create policy attachments_update on storage.objects for update to authenticated
  using (bucket_id = 'attachments' and owner_id = (select auth.uid())::text)
  with check (bucket_id = 'attachments' and owner_id = (select auth.uid())::text);
create policy attachments_delete on storage.objects for delete to authenticated
  using (bucket_id = 'attachments' and (owner_id = (select auth.uid())::text
         or public.has_permission(public.internal_attachment_module(name), 'delete')));

-- حدود الحجم والأنواع (الواجهة تضغط الصور إلى jpeg/webp وتحدّ الملفات بـ 25MB)
update storage.buckets set file_size_limit = 26214400 where id = 'attachments';
update storage.buckets set file_size_limit = 5242880,
       allowed_mime_types = array['image/jpeg','image/png','image/webp','image/gif','image/avif']
 where id = 'product-images';

-- ═══════════ M2: الإشعارات — قراءة فقط عدا علامة «مقروء» ═══════════
revoke update on public.notifications from anon, authenticated;
grant update (is_read) on public.notifications to authenticated;
drop policy if exists upd on public.notifications;
create policy upd on public.notifications for update to authenticated
  using ((user_id = (select auth.uid())) or ((role_id = (select p.role_id from public.profiles p where p.id = (select auth.uid())))
         and ((branch_id is null) or (branch_id = any ((select public.my_branch_ids())::uuid[])))))
  with check ((user_id = (select auth.uid())) or ((role_id = (select p.role_id from public.profiles p where p.id = (select auth.uid())))
         and ((branch_id is null) or (branch_id = any ((select public.my_branch_ids())::uuid[])))));

-- ═══════════ L2: لا تنفيذ لـ anon إلا للدالتين اللازمتين قبل الدخول ═══════════
revoke execute on function public.fn_decide_complaint(uuid, text, text) from public, anon;
revoke execute on function public.fn_submit_complaint(jsonb) from public, anon;
revoke execute on function public.fn_set_my_dashboard_actions(jsonb) from public, anon;
grant execute on function public.fn_decide_complaint(uuid, text, text) to authenticated, service_role;
grant execute on function public.fn_submit_complaint(jsonb) to authenticated, service_role;
grant execute on function public.fn_set_my_dashboard_actions(jsonb) to authenticated, service_role;
-- الدوال الجديدة لا تُنفَّذ من الخارج (المحفّزات تعمل بصلاحية المالك)
revoke all on function public.trg_profiles_guard() from public, anon, authenticated;
revoke all on function public.trg_roles_guard() from public, anon, authenticated;
revoke all on function public.trg_role_permissions_guard() from public, anon, authenticated;

-- ═══════════ L5: عتبات فصل المهام للمخوّلين فقط ═══════════
drop policy if exists sel on public.settings;
create policy sel on public.settings for select to authenticated
  using (key not like 'sod.%' or (select public.has_permission('sod', 'view')) or (select public.has_permission('settings', 'view')));

drop policy if exists sel on public.sod_policies;
create policy sel on public.sod_policies for select to authenticated
  using ((select public.has_permission('sod', 'view')) or (select public.has_permission('sod', 'approve')));

-- ═══════════ L6: pg_trgm خارج public ═══════════
create schema if not exists extensions;
alter extension pg_trgm set schema extensions;
