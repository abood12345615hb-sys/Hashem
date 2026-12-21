-- patch 47: البوث يتبع المخزن الرئيسي فقط، ولا يتبع أي فرع.
-- 1) أي بوث يُربط تلقائياً بالمخزن الرئيسي (مهما أرسلت الواجهة).
-- 2) إنشاء مستخدم بدور «بوث» على المخزن الرئيسي يُنشئ له بوثاً مستقلاً تلقائياً (كان الحفظ يفشل)،
--    فيبقى مخزون البوث ومبيعاته ووردياته منفصلة عن المخزن الرئيسي.
create or replace function public.trg_branch_kiosk_check()
 returns trigger language plpgsql security definer set search_path to 'public'
as $function$
begin
  if new.is_kiosk then
    if new.type <> 'branch' then raise exception 'KIOSK_PARENT_INVALID'; end if;
    select id into new.parent_branch_id from public.branches where type = 'main_warehouse' order by created_at limit 1;
    if new.parent_branch_id is null then raise exception 'KIOSK_PARENT_INVALID'; end if;
    if exists (select 1 from public.branches k where k.parent_branch_id = new.id) then
      raise exception 'KIOSK_PARENT_INVALID';
    end if;
  else
    new.parent_branch_id := null;
  end if;
  return new;
end $function$;

create or replace function public.trg_profile_kiosk_check()
 returns trigger language plpgsql security definer set search_path to 'public'
as $function$
declare v_name text; v_code bigint;
begin
  if not exists (select 1 from public.roles r where r.id = new.role_id and r.code = 'kiosk') then return new; end if;
  if exists (select 1 from public.branches b where b.id = new.branch_id and b.is_kiosk) then return new; end if;

  if exists (select 1 from public.branches b where b.id = new.branch_id and b.type = 'main_warehouse') then
    v_name := trim(new.full_name);
    if v_name not like 'بوث%' then v_name := 'بوث ' || v_name; end if;
    perform pg_advisory_xact_lock(hashtext('branches.code'));
    select coalesce(max(code::bigint), 0) + 1 into v_code from public.branches where code ~ '^[0-9]{1,9}$';
    insert into public.branches (code, name, type, is_kiosk) values (v_code::text, v_name, 'branch', true)
    returning id into new.branch_id;
    return new;
  end if;
  raise exception 'KIOSK_ROLE_NEEDS_KIOSK_BRANCH';
end $function$;

-- البوثات القائمة (إن وُجدت) تنتقل إلى المخزن الرئيسي
update public.branches set is_kiosk = true where is_kiosk;
