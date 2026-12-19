-- Patch 36b — رموز أخطاء واضحة لمحفّزات الحماية (تعرضها الواجهة عبر lib/errors.ts)

create or replace function public.trg_profiles_guard()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_uid uuid := auth.uid(); v_super uuid := public.internal_super_role_id();
begin
  if v_uid is null or public.is_super_admin() then return new; end if;

  if tg_op = 'INSERT' then
    if new.role_id = v_super then raise exception 'SUPER_ADMIN_ROLE_RESERVED'; end if;
    return new;
  end if;

  -- حساب مدير النظام لا يعدّله غيره
  if old.role_id = v_super then raise exception 'SUPER_ADMIN_PROTECTED'; end if;
  if new.role_id = v_super then raise exception 'SUPER_ADMIN_ROLE_RESERVED'; end if;
  -- لا أحد يغيّر دوره أو فرعه أو حالة حسابه بنفسه
  if old.id = v_uid and (new.role_id is distinct from old.role_id
                         or new.is_active is distinct from old.is_active
                         or new.branch_id is distinct from old.branch_id) then
    raise exception 'SELF_ACCOUNT_LOCKED';
  end if;
  return new;
end $$;

create or replace function public.trg_roles_guard()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_uid uuid := auth.uid(); v_mine uuid;
begin
  if v_uid is null or public.is_super_admin() then return coalesce(new, old); end if;
  select role_id into v_mine from public.profiles where id = v_uid;

  if tg_op = 'INSERT' then
    if new.code = 'super_admin' then raise exception 'SUPER_ADMIN_ROLE_RESERVED'; end if;
    return new;
  end if;
  if old.code = 'super_admin' then raise exception 'SUPER_ADMIN_PROTECTED'; end if;
  if old.id = v_mine then raise exception 'SELF_ROLE_LOCKED'; end if;
  if tg_op = 'UPDATE' and new.code is distinct from old.code then
    raise exception 'ROLE_CODE_LOCKED';
  end if;
  return coalesce(new, old);
end $$;

create or replace function public.trg_role_permissions_guard()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_uid uuid := auth.uid(); v_mine uuid; v_super uuid; m text; a text;
begin
  if v_uid is null or public.is_super_admin() then return coalesce(new, old); end if;
  select role_id into v_mine from public.profiles where id = v_uid;
  v_super := public.internal_super_role_id();

  if tg_op in ('UPDATE', 'DELETE') and (old.role_id = v_super or old.role_id = v_mine) then
    raise exception 'ROLE_PERMISSIONS_LOCKED';
  end if;
  if tg_op in ('INSERT', 'UPDATE') and (new.role_id = v_super or new.role_id = v_mine) then
    raise exception 'ROLE_PERMISSIONS_LOCKED';
  end if;

  if tg_op <> 'DELETE' then
    select module, action into m, a from public.permissions where id = new.permission_id;
    if not public.has_permission(m, a) then raise exception 'CANNOT_GRANT_UNOWNED: %:%', m, a; end if;
  end if;
  return coalesce(new, old);
end $$;

