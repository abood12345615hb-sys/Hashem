-- ═══════════════════════════════════════════════════════════════════════════
-- Patch 38 — إرسال إشعارات من مدير النظام (لجميع الموظفين / المدراء / أدوار / فروع / موظفين محددين)
--   • admin_broadcasts: سجل الرسائل المرسلة (يراه مدير النظام فقط)
--   • fn_admin_broadcast: مدير النظام فقط، حد 20 رسالة في الساعة، تُسجَّل في سجل العمليات
--   • كل مستلم يحصل على إشعار شخصي (user_id) فيصل لجرس الإشعارات ولأجهزته (Push) عبر patch 37
-- ═══════════════════════════════════════════════════════════════════════════

create table if not exists public.admin_broadcasts (
  id          uuid primary key default gen_random_uuid(),
  title       text not null check (length(btrim(title)) between 1 and 120),
  body        text check (body is null or length(body) <= 1000),
  target      text not null check (target in ('all', 'managers', 'roles', 'branches', 'users')),
  target_ids  uuid[] not null default '{}',
  priority    text not null default 'normal' check (priority in ('normal', 'important')),
  recipients  int not null default 0,
  created_by  uuid references public.profiles(id) on delete set null,
  created_at  timestamptz not null default now()
);
create index if not exists admin_broadcasts_created_idx on public.admin_broadcasts (created_at desc);

alter table public.admin_broadcasts enable row level security;
drop policy if exists sel on public.admin_broadcasts;
create policy sel on public.admin_broadcasts for select to authenticated using (
  exists (select 1 from public.profiles p join public.roles r on r.id = p.role_id
          where p.id = (select auth.uid()) and p.is_active and r.code = 'super_admin'));
revoke insert, update, delete, truncate on public.admin_broadcasts from anon, authenticated;

-- أدوار «المدراء»
create or replace function public.internal_manager_roles()
returns text[] language sql immutable as $$ select array['branch_manager', 'warehouse_manager', 'head_office'] $$;

create or replace function public.fn_admin_broadcast(
  p_title text, p_body text, p_target text, p_ids uuid[] default '{}', p_priority text default 'normal')
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  v_uid uuid := auth.uid();
  v_id uuid;
  v_count int;
  v_title text := btrim(coalesce(p_title, ''));
  v_body text := nullif(btrim(coalesce(p_body, '')), '');
  v_ids uuid[] := coalesce(p_ids, '{}');
begin
  if v_uid is null or not exists (
    select 1 from public.profiles p join public.roles r on r.id = p.role_id
    where p.id = v_uid and p.is_active and r.code = 'super_admin') then
    raise exception 'FORBIDDEN';
  end if;
  if length(v_title) not between 1 and 120 or length(coalesce(v_body, '')) > 1000
     or p_target not in ('all', 'managers', 'roles', 'branches', 'users')
     or coalesce(p_priority, 'normal') not in ('normal', 'important')
     or (p_target in ('roles', 'branches', 'users') and cardinality(v_ids) = 0)
     or cardinality(v_ids) > 1000 then
    raise exception 'BROADCAST_INVALID';
  end if;
  if (select count(*) from public.admin_broadcasts where created_by = v_uid and created_at > now() - interval '1 hour') >= 20 then
    raise exception 'BROADCAST_RATE_LIMIT';
  end if;

  insert into public.admin_broadcasts (title, body, target, target_ids, priority, created_by)
  values (v_title, v_body, p_target, case when p_target in ('all', 'managers') then '{}' else v_ids end, coalesce(p_priority, 'normal'), v_uid)
  returning id into v_id;

  insert into public.notifications (user_id, type, title, body, ref_table, ref_id, priority)
  select p.id, 'admin_message', v_title, v_body, 'admin_broadcasts', v_id, coalesce(p_priority, 'normal')
  from public.profiles p join public.roles r on r.id = p.role_id
  where p.is_active and p.id <> v_uid
    and case p_target
      when 'all' then true
      when 'managers' then r.code = any (public.internal_manager_roles())
      when 'roles' then p.role_id = any (v_ids)
      when 'branches' then p.branch_id = any (v_ids)
      when 'users' then p.id = any (v_ids)
    end;
  get diagnostics v_count = row_count;

  if v_count = 0 then raise exception 'BROADCAST_NO_RECIPIENTS'; end if;
  update public.admin_broadcasts set recipients = v_count where id = v_id;

  perform public.internal_audit('notifications', 'broadcast', 'admin_broadcasts', v_id, null,
    jsonb_build_object('target', p_target, 'recipients', v_count, 'priority', coalesce(p_priority, 'normal')),
    'إرسال إشعار: ' || v_title);
  return jsonb_build_object('id', v_id, 'recipients', v_count);
end $$;

revoke all on function public.fn_admin_broadcast(text, text, text, uuid[], text) from public, anon;
grant execute on function public.fn_admin_broadcast(text, text, text, uuid[], text) to authenticated;
revoke all on function public.internal_manager_roles() from public, anon, authenticated;
