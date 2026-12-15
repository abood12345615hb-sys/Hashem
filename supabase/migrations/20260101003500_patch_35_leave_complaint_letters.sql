-- ============================================================================
-- patch 35: قوالب الطلبات الرسمية (إجازة / شكوى) لكل الموظفين مع إرسالها للمدراء
--  • طلب الإجازة: حقول القالب (الصفة الوظيفية/الإدارة، تاريخ الطلب) + إشعار المدراء
--  • الشكاوى: جدول جديد + إرسال/نظر المدير + إشعار المدراء، وصلاحيات القسم complaints
-- ============================================================================

alter table public.leave_requests
  add column if not exists job_title    text,
  add column if not exists department   text,
  add column if not exists request_date date not null default current_date;

create or replace function public.fn_request_leave(p jsonb) returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_emp uuid := nullif(p ->> 'employee_id', '')::uuid; v_own uuid; v_branch uuid; v_from date := (p ->> 'from_date')::date;
  v_to date := coalesce(nullif(p ->> 'to_date', '')::date, (p ->> 'from_date')::date); v_id uuid; v_name text; v_days numeric;
begin
  select employee_id into v_own from public.profiles where id = auth.uid();
  v_emp := coalesce(v_emp, v_own);
  if v_emp is null then raise exception 'NO_EMPLOYEE_LINK'; end if;
  select branch_id, full_name into v_branch, v_name from public.employees where id = v_emp;
  if v_emp is distinct from v_own then
    if not public.has_permission('leaves','create') then raise exception 'FORBIDDEN'; end if;
    if not public.can_access_branch(v_branch) then raise exception 'FORBIDDEN_BRANCH'; end if;
  end if;
  if v_from is null or v_to < v_from then raise exception 'INVALID_DATES'; end if;
  if not exists (select 1 from public.leave_types where id = nullif(p ->> 'leave_type_id', '')::uuid and is_active) then raise exception 'INVALID_KIND'; end if;
  if exists (select 1 from public.leave_requests where employee_id = v_emp and status in ('pending','approved')
              and from_date <= v_to and to_date >= v_from) then raise exception 'LEAVE_OVERLAP'; end if;
  v_days := coalesce(nullif(p ->> 'days', '')::numeric, (v_to - v_from + 1));
  insert into public.leave_requests (employee_id, leave_type_id, from_date, to_date, days, reason, job_title, department)
  values (v_emp, (p ->> 'leave_type_id')::uuid, v_from, v_to, v_days, nullif(p ->> 'reason', ''),
          nullif(trim(p ->> 'job_title'), ''), nullif(trim(p ->> 'department'), ''))
  returning id into v_id;
  perform public.internal_notify('new_leave', 'طلب إجازة جديد', coalesce(v_name, '') || ' — ' || v_days || ' يوم',
                                 'leave_requests', v_id, v_branch, array['super_admin','head_office','branch_manager']);
  return v_id;
end $$;

-- ───────── الشكاوى ─────────
create sequence if not exists public.complaint_no_seq;
create table if not exists public.complaints (
  id                   uuid primary key default gen_random_uuid(),
  complaint_no         text not null unique default ('CMP-' || to_char(now(), 'YYYY') || '-' || lpad(nextval('public.complaint_no_seq')::text, 5, '0')),
  employee_id          uuid not null references public.employees(id),      -- مقدّم الشكوى
  branch_id            uuid references public.branches(id),
  job_title            text,
  department           text,
  addressed_to         text,                                               -- «مدير قسم ...»
  against_name         text not null,                                      -- الموظف المشكو بحقه
  against_employee_id  uuid references public.employees(id),
  subject              text not null default 'شكوى',
  details              text not null,
  status               text not null default 'pending' check (status in ('pending','reviewing','resolved','rejected','cancelled')),
  decided_by           uuid,
  decided_at           timestamptz,
  decision_note        text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  created_by uuid default auth.uid()
);
create index if not exists idx_complaints_status on public.complaints (status, created_at desc);
create index if not exists idx_complaints_employee on public.complaints (employee_id, created_at desc);

drop trigger if exists set_updated_at on public.complaints;
create trigger set_updated_at before update on public.complaints for each row execute function public.trg_set_updated_at();
drop trigger if exists audit on public.complaints;
create trigger audit after insert or update or delete on public.complaints for each row execute function public.trg_audit('complaints');

alter table public.complaints enable row level security;
drop policy if exists sel on public.complaints;
create policy sel on public.complaints for select to authenticated
  using (created_by = auth.uid()
         or (public.has_permission('complaints','view') and (branch_id is null or public.can_access_branch(branch_id))));
-- مقدّم الشكوى يسحب شكواه المعلّقة فقط
drop policy if exists upd on public.complaints;
create policy upd on public.complaints for update to authenticated
  using (status = 'pending' and created_by = auth.uid()) with check (status = 'cancelled' and created_by = auth.uid());
grant select, update on public.complaints to authenticated;

create or replace function public.fn_submit_complaint(p jsonb) returns uuid
language plpgsql security definer set search_path = public as $$
declare v_own uuid; v_branch uuid; v_name text; v_id uuid; v_no text;
begin
  select employee_id into v_own from public.profiles where id = auth.uid();
  if v_own is null then raise exception 'NO_EMPLOYEE_LINK'; end if;
  if nullif(trim(p ->> 'against_name'), '') is null or nullif(trim(p ->> 'details'), '') is null then raise exception 'COMPLAINT_DATA_REQUIRED'; end if;
  select branch_id, full_name into v_branch, v_name from public.employees where id = v_own;
  insert into public.complaints (employee_id, branch_id, job_title, department, addressed_to, against_name, against_employee_id, subject, details)
  values (v_own, v_branch, nullif(trim(p ->> 'job_title'), ''), nullif(trim(p ->> 'department'), ''), nullif(trim(p ->> 'addressed_to'), ''),
          trim(p ->> 'against_name'), nullif(p ->> 'against_employee_id', '')::uuid, coalesce(nullif(trim(p ->> 'subject'), ''), 'شكوى'), trim(p ->> 'details'))
  returning id, complaint_no into v_id, v_no;
  perform public.internal_notify('new_complaint', 'شكوى جديدة ' || v_no, coalesce(v_name, '') || ' ضد ' || trim(p ->> 'against_name'),
                                 'complaints', v_id, v_branch, array['super_admin','head_office','branch_manager']);
  return v_id;
end $$;

create or replace function public.fn_decide_complaint(p_id uuid, p_status text, p_note text default null) returns void
language plpgsql security definer set search_path = public as $$
declare r public.complaints%rowtype;
begin
  if not public.has_permission('complaints','approve') then raise exception 'FORBIDDEN'; end if;
  if p_status not in ('reviewing','resolved','rejected') then raise exception 'INVALID_STATUS: %', p_status; end if;
  select * into r from public.complaints where id = p_id for update;
  if not found then raise exception 'NOT_FOUND'; end if;
  if r.branch_id is not null and not public.can_access_branch(r.branch_id) then raise exception 'FORBIDDEN_BRANCH'; end if;
  if r.status in ('resolved','rejected','cancelled') then raise exception 'INVALID_STATUS: %', r.status; end if;
  update public.complaints set status = p_status, decided_by = auth.uid(), decided_at = now(), decision_note = nullif(trim(p_note), '') where id = p_id;
end $$;

-- ───────── الصلاحيات ─────────
insert into public.permissions (module, action)
select 'complaints', a from unnest(array['view','create','update','delete','print','export','approve','cancel']) a
on conflict do nothing;

insert into public.role_permissions (role_id, permission_id)
select r.id, p.id from public.roles r join public.permissions p on p.module = 'complaints'
where r.code in ('super_admin','head_office')
on conflict do nothing;

insert into public.role_permissions (role_id, permission_id)
select r.id, p.id from public.roles r join public.permissions p on p.module = 'complaints' and p.action in ('view','approve','print')
where r.code = 'branch_manager'
on conflict do nothing;
