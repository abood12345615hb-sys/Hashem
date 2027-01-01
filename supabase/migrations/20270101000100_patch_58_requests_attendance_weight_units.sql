-- ═════════════════════════════════════════════════════════════════════════
-- patch 58 — طلبات البضاعة بالاسم، الحضور للمدراء، منتجات الوزن بالجرام (1/1/2027)
--  1) وحدات الوزن: الكمية تُحفظ بوحدة المنتج (كيلو) وتُعرض وتُدخل بالجرام: 1 كيلو = 1000 جرام. الأسعار تبقى للوحدة.
--  2) طلب البضاعة: الكمية اختيارية، ومدير المخزن (أو الإدارة) يحددها عند الاعتماد وينشئ التحويل.
--  3) الحضور: لكل مدير ملف موظف تلقائياً، والتعديل اليدوي لمدير النظام والإدارة الرئيسية فقط (صلاحية تعديل الحضور).
-- ═════════════════════════════════════════════════════════════════════════

-- 1) وحدات الوزن ──────────────────────────────────────────────────────────
alter table public.units add column if not exists grams numeric(12,3);
alter table public.units drop constraint if exists units_grams_check;
alter table public.units add constraint units_grams_check check (grams is null or grams > 0);
comment on column public.units.grams is 'كم جراماً في الوحدة الواحدة (كيلو = 1000). فارغ = ليست وحدة وزن';

-- الوحدات المعروفة تأخذ وزنها تلقائياً من اسمها
create or replace function public.internal_unit_grams(p_name text) returns numeric
language sql immutable set search_path = public as $$
  select case regexp_replace(translate(lower(coalesce(p_name, '')), 'غ', 'ج'), '[\s.]', '', 'g')
    when 'كيلو' then 1000 when 'كيلوجرام' then 1000 when 'كجم' then 1000 when 'كج' then 1000 when 'kg' then 1000
    when 'نصكيلو' then 500 when 'نصفكيلو' then 500 when 'ربعكيلو' then 250
    when 'جرام' then 1 when 'جم' then 1 when 'g' then 1 end
$$;
create or replace function public.trg_unit_grams() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.grams := coalesce(new.grams, public.internal_unit_grams(new.name));
  return new;
end $$;
drop trigger if exists unit_grams on public.units;
create trigger unit_grams before insert or update on public.units for each row execute function public.trg_unit_grams();
update public.units set grams = public.internal_unit_grams(name) where grams is null and public.internal_unit_grams(name) is not null;
insert into public.units (name, abbreviation)
select 'كيلو', 'كجم' where not exists (select 1 from public.units where grams = 1000);

-- الكمية كنص للإشعارات: «500 جرام» لمنتجات الوزن، وإلا الرقم
create or replace function public.internal_qty_text(p_product uuid, p_qty numeric) returns text
language sql stable security definer set search_path = public as $$
  select coalesce((select trim_scale(round(p_qty * u.grams, 1))::text || ' جرام'
                     from public.products p join public.units u on u.id = p.unit_id
                    where p.id = p_product and u.grams is not null), trim_scale(p_qty)::text)
$$;

create or replace function public.trg_stock_movement_apply() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_old_qty numeric; v_old_avg numeric; v_new_avg numeric; v_new_qty numeric;
  v_min numeric; v_name text;
begin
  insert into public.stock_balances (branch_id, product_id) values (new.branch_id, new.product_id)
  on conflict do nothing;

  select qty_on_hand, avg_cost into v_old_qty, v_old_avg
  from public.stock_balances where branch_id = new.branch_id and product_id = new.product_id for update;

  v_new_qty := v_old_qty + new.qty_in - new.qty_out;
  if v_new_qty < 0 then
    raise exception 'INSUFFICIENT_STOCK: product %, branch %', new.product_id, new.branch_id;
  end if;

  v_new_avg := v_old_avg;
  if new.qty_in > 0 and new.movement_type in ('purchase','transfer_in','opening') and new.unit_cost > 0 then
    v_new_avg := ((v_old_qty * v_old_avg) + (new.qty_in * new.unit_cost)) / (v_old_qty + new.qty_in);
  end if;

  update public.stock_balances
     set qty_on_hand = v_new_qty, avg_cost = v_new_avg, updated_at = now()
   where branch_id = new.branch_id and product_id = new.product_id;

  if new.qty_out > 0 then
    select min_stock, name into v_min, v_name from public.products where id = new.product_id;
    if v_min > 0 and v_old_qty > v_min and v_new_qty <= v_min then
      perform public.internal_notify('low_stock', 'انخفاض مخزون: ' || v_name,
        'الكمية الحالية ' || public.internal_qty_text(new.product_id, v_new_qty) || ' (الحد الأدنى ' || public.internal_qty_text(new.product_id, v_min) || ')',
        'products', new.product_id, new.branch_id, array['warehouse_manager','head_office','branch_manager']);
    end if;
  end if;
  perform public.internal_apply_layers(new);
  return new;
end $$;

-- 2) طلبات البضاعة ────────────────────────────────────────────────────────
alter table public.stock_request_items alter column qty_requested drop not null;
comment on column public.stock_request_items.qty_requested is 'فارغ = طُلب بالاسم فقط، والكمية يحددها مدير المخزن عند الاعتماد';

-- من يعتمد الطلبات ويحدد كمياتها وينشئ تحويلها
create or replace function public.internal_can_decide_requests() returns boolean
language sql stable security definer set search_path = public as $$
  select public.has_permission('requests', 'approve')  -- افتراضياً: مدير النظام والإدارة الرئيسية ومدير المخزن
$$;

create or replace function public.fn_create_stock_request(p jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare v_branch uuid; v_id uuid; v_no text; it jsonb; v_qty numeric;
begin
  if not public.has_permission('requests','create') then raise exception 'FORBIDDEN'; end if;
  v_branch := coalesce(nullif(p->>'branch_id','')::uuid, public.auth_branch_id());
  if not public.can_access_branch(v_branch) then raise exception 'FORBIDDEN_BRANCH'; end if;
  if jsonb_typeof(p->'items') is distinct from 'array' or jsonb_array_length(p->'items') = 0 then
    raise exception 'EMPTY_REQUEST';
  end if;

  insert into public.stock_requests (branch_id, note)
  values (v_branch, nullif(p->>'note',''))
  returning id, request_no into v_id, v_no;

  for it in select * from jsonb_array_elements(p->'items') loop
    v_qty := nullif(it->>'qty','')::numeric;   -- فارغ: بالاسم فقط
    if v_qty <= 0 then raise exception 'INVALID_QTY'; end if;
    insert into public.stock_request_items (request_id, product_id, qty_requested, note)
    values (v_id, (it->>'product_id')::uuid, v_qty, nullif(it->>'note',''));
  end loop;

  return jsonb_build_object('id', v_id, 'request_no', v_no);
end $$;

create or replace function public.fn_approve_request(p_request uuid, p_items jsonb default null::jsonb) returns text
language plpgsql security definer set search_path = public as $$
declare
  r public.stock_requests%rowtype; i public.stock_request_items%rowtype;
  v_main uuid := public.internal_main_branch();
  v_want numeric; v_avail numeric; v_qty numeric; v_dec text;
  v_ok int := 0; v_full int := 0; v_n int := 0; v_status request_status;
  v_used jsonb := '{}'::jsonb;
  v_missing text[] := '{}';
begin
  if not public.internal_can_decide_requests() then raise exception 'FORBIDDEN'; end if;
  select * into r from public.stock_requests where id = p_request for update;
  if not found then raise exception 'REQUEST_NOT_FOUND'; end if;
  if r.status not in ('new','under_review') then raise exception 'INVALID_STATUS: %', r.status; end if;

  for i in select * from public.stock_request_items where request_id = p_request order by created_at, id loop
    v_want := i.qty_requested;
    if p_items is not null then
      v_want := coalesce((select (e ->> 'qty_approved')::numeric from jsonb_array_elements(p_items) e
                           where (e ->> 'item_id')::uuid = i.id limit 1), i.qty_requested);
    end if;
    if v_want is null then raise exception 'REQUEST_QTY_REQUIRED: %', (select name from public.products where id = i.product_id); end if;
    if v_want < 0 or v_want > i.qty_requested then raise exception 'INVALID_APPROVED_QTY'; end if;

    select greatest(coalesce(sb.qty_on_hand - sb.qty_reserved, 0), 0) into v_avail
      from public.stock_balances sb where sb.branch_id = v_main and sb.product_id = i.product_id;
    v_avail := greatest(coalesce(v_avail, 0) - coalesce((v_used ->> i.product_id::text)::numeric, 0), 0);

    v_qty := least(v_want, v_avail);
    -- بلا كمية مطلوبة: القياس على ما حدده مدير المخزن
    v_dec := case when v_qty <= 0 then 'rejected' when v_qty < coalesce(i.qty_requested, v_want) then 'partial' else 'approved' end;
    if v_avail <= 0 then
      v_missing := v_missing || (select name from public.products where id = i.product_id);
    end if;

    update public.stock_request_items
       set qty_approved = v_qty, qty_available = v_avail, decision = v_dec,
           note = case when v_avail <= 0 then 'غير متوفر في المخزن الرئيسي'
                       when v_qty < v_want then 'المتوفر ' || public.internal_qty_text(i.product_id, v_avail) || ' فقط'
                       else note end
     where id = i.id;
    v_used := v_used || jsonb_build_object(i.product_id::text, coalesce((v_used ->> i.product_id::text)::numeric, 0) + v_qty);
    v_n := v_n + 1;
    if v_dec <> 'rejected' then v_ok := v_ok + 1; end if;
    if v_dec = 'approved' then v_full := v_full + 1; end if;
  end loop;

  v_status := case when v_ok = 0 then 'rejected' when v_full < v_n then 'partially_approved' else 'approved' end;
  update public.stock_requests
     set status = v_status, approved_by = auth.uid(), approved_at = now(),
         reviewed_by = coalesce(reviewed_by, auth.uid())
   where id = p_request;

  if array_length(v_missing, 1) > 0 then
    perform public.internal_notify('request_unavailable', 'منتجات غير متوفرة في طلب ' || r.request_no,
      'رُفضت لعدم توفرها: ' || array_to_string(v_missing, '، '), 'stock_requests', r.id, r.branch_id, array['branch_manager']);
  end if;
  return v_status::text;
end $$;

-- إنشاء تحويل الطلب: مدير المخزن أيضاً (بقية الدالة كما هي)
do $$
declare v_def text := pg_get_functiondef('public.fn_create_transfer(jsonb)'::regprocedure);
  v_old text := 'not public.is_discount_manager() then raise exception ''FORBIDDEN_REQUEST_TRANSFER''';
begin
  if position('internal_can_decide_requests' in v_def) > 0 then return; end if;
  if position(v_old in v_def) = 0 then raise exception 'patch 58: fn_create_transfer changed'; end if;
  execute replace(v_def, v_old, 'not public.internal_can_decide_requests() then raise exception ''FORBIDDEN_REQUEST_TRANSFER''');
end $$;

-- نص الحالة بالعربية في إشعار الفرع (كان يصل بالرمز الإنجليزي)
create or replace function public.trg_request_events() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' or old.status is distinct from new.status then
    insert into public.stock_request_status_log (request_id, status) values (new.id, new.status::text);
  end if;
  if tg_op = 'INSERT' then
    perform public.internal_notify('new_request', 'طلب بضاعة جديد', 'طلب رقم ' || new.request_no,
      'stock_requests', new.id, new.branch_id, array['warehouse_manager','head_office']);
  elsif old.status is distinct from new.status and new.status in ('approved','partially_approved','rejected') then
    perform public.internal_notify('request_decision', 'تم البتّ في طلبكم رقم ' || new.request_no,
      'الحالة: ' || case new.status::text when 'approved' then 'معتمد' when 'partially_approved' then 'معتمد جزئياً' else 'مرفوض' end,
      'stock_requests', new.id, new.branch_id, array['branch_manager']);
  end if;
  return new;
end $$;

-- 3) الحضور والانصراف ─────────────────────────────────────────────────────
-- لكل مدير ملف موظف: يُربط بالملف الموجود بنفس الاسم إن لم يكن مربوطاً بغيره، وإلا يُنشأ ملف جديد (بلا راتب حتى تحدده الإدارة)
create or replace function public.trg_profile_manager_employee() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_role public.roles%rowtype; v_name text := regexp_replace(trim(new.full_name), '\s+', ' ', 'g');
begin
  if new.employee_id is not null or not new.is_active then return new; end if;
  select * into v_role from public.roles where id = new.role_id;
  if v_role.code not in ('super_admin', 'head_office', 'accountant', 'warehouse_manager', 'branch_manager') then return new; end if;
  select e.id into new.employee_id from public.employees e
   where e.status = 'active' and regexp_replace(trim(e.full_name), '\s+', ' ', 'g') = v_name
     and not exists (select 1 from public.profiles x where x.employee_id = e.id and x.id <> new.id)
   order by (e.branch_id = new.branch_id) desc, e.created_at limit 1;
  if new.employee_id is null then
    insert into public.employees (branch_id, full_name, job_title, phone)
    values (new.branch_id, v_name, v_role.name, new.phone) returning id into new.employee_id;
  end if;
  return new;
end $$;
drop trigger if exists profile_manager_employee on public.profiles;
create trigger profile_manager_employee before insert or update of role_id, employee_id, is_active, branch_id on public.profiles
  for each row execute function public.trg_profile_manager_employee();
update public.profiles p set employee_id = null
  from public.roles r
 where r.id = p.role_id and p.employee_id is null and p.is_active
   and r.code in ('super_admin', 'head_office', 'accountant', 'warehouse_manager', 'branch_manager');

create or replace function public.fn_save_attendance(p jsonb) returns uuid
language plpgsql security definer set search_path = public as $$
declare v_emp uuid := nullif(p ->> 'employee_id', '')::uuid; v_branch uuid; v_id uuid; v_status text := coalesce(nullif(p ->> 'status', ''), 'present');
begin
  if not public.has_permission('attendance','update') then raise exception 'FORBIDDEN'; end if;
  select branch_id into v_branch from public.employees where id = v_emp;
  if v_branch is null then raise exception 'PARTY_REQUIRED'; end if;
  if not public.can_access_branch(v_branch) then raise exception 'FORBIDDEN_BRANCH'; end if;
  if v_status not in ('present','absent','late','leave','holiday') then raise exception 'INVALID_STATUS: %', v_status; end if;
  insert into public.attendance (employee_id, branch_id, work_date, check_in, check_out, status, late_minutes, overtime_minutes, note)
  values (v_emp, v_branch, (p ->> 'work_date')::date, nullif(p ->> 'check_in', '')::timestamptz, nullif(p ->> 'check_out', '')::timestamptz,
          v_status, coalesce(nullif(p ->> 'late_minutes', '')::int, 0), coalesce(nullif(p ->> 'overtime_minutes', '')::int, 0), nullif(p ->> 'note', ''))
  on conflict (employee_id, work_date) do update
    set check_in = excluded.check_in, check_out = excluded.check_out, status = excluded.status,
        late_minutes = excluded.late_minutes, overtime_minutes = excluded.overtime_minutes, note = excluded.note
  returning id into v_id;
  return v_id;
end $$;

-- مصفوفة الصلاحيات تطابق القاعدة: الحضور عرضٌ فقط لغير الإدارة، والبوث والبائع يرى كلٌّ حضوره وإجازاته هو فقط،
-- وأنواع الإجازات تعدّلها الإدارة، والإجازة لموظف آخر لمن يعتمدها أو للمحاسب
delete from public.role_permissions rp using public.roles r, public.permissions pm
 where r.id = rp.role_id and pm.id = rp.permission_id and (
   (pm.module = 'attendance' and pm.action in ('create','update','approve','cancel') and r.code not in ('super_admin','head_office'))
   or (pm.module in ('attendance','leaves') and r.code in ('kiosk','sales_staff'))
   or (pm.module = 'leaves' and pm.action = 'update' and r.code not in ('super_admin','head_office'))
   or (pm.module = 'leaves' and pm.action = 'create' and r.code = 'warehouse_manager'));

-- صلاحيات التنفيذ ─────────────────────────────────────────────────────────
revoke all on function public.internal_unit_grams(text) from public, anon, authenticated;
revoke all on function public.trg_unit_grams() from public, anon, authenticated;
revoke all on function public.internal_qty_text(uuid, numeric) from public, anon, authenticated;
revoke all on function public.internal_can_decide_requests() from public, anon, authenticated;
revoke all on function public.trg_profile_manager_employee() from public, anon, authenticated;
