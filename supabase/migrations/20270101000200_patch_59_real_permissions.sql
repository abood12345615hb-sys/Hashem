-- ═════════════════════════════════════════════════════════════════════════
-- patch 59 — كل خانة في شاشة الصلاحيات لها أثر فعلي (1/1/2027)
--  فحص المصفوفة وجد 252 خانة من 443 بلا أي أثر (طباعة/تصدير/حذف لأقسام لا تملكها...)، وخانات يتجاوزها دور ثابت في الكود.
--  1) حذف الخانات الوهمية  2) الأرباح وتجاوز الخصم والاستلام تتبع المصفوفة  3) إلغاء المصروف وأمر البيع لهما صلاحية «إلغاء»
--  الافتراضي لكل دور لا يتغير، عدا سحب «طباعة/تصدير» حيث لا توجد طباعة أصلاً.
-- ═════════════════════════════════════════════════════════════════════════

-- 1) الخانات الوهمية: الحذف النهائي لمدير النظام فقط (تفرضه has_permission) فلا خانة له
delete from public.permissions p
 where not exists (
   select 1 from (values
  ('accounting', 'approve,cancel,create,print,update,view'),
  ('amortization', 'cancel,create,view'),
  ('analytics', 'view'),
  ('attendance', 'update,view'),
  ('audit', 'export,view'),
  ('bad_debts', 'cancel,create,view'),
  ('branch_accounts', 'approve,create,view'),
  ('branches', 'create,update,view'),
  ('budgets', 'approve,create,update,view'),
  ('cashbox', 'create,update,view'),
  ('categories', 'create,update,view'),
  ('cheques', 'approve,create,view'),
  ('commissions', 'create,view'),
  ('complaints', 'approve,view'),
  ('costs', 'view'),
  ('currencies', 'create,update,view'),
  ('custody', 'approve,cancel,create,view'),
  ('customers', 'create,update,view'),
  ('damaged', 'approve,create,view'),
  ('dashboard', 'view'),
  ('discounts', 'approve'),
  ('employees', 'create,update,view'),
  ('exchanges', 'create,view'),
  ('expenses', 'approve,cancel,create,update,view'),
  ('fixed_assets', 'approve,create,update,view'),
  ('fund_transfers', 'approve,cancel,create,view'),
  ('gifts', 'create,update,view'),
  ('income', 'create,view'),
  ('inventory', 'view'),
  ('kiosk_permits', 'create,update,view'),
  ('leaves', 'approve,create,update,view'),
  ('loans', 'cancel,create,update,view'),
  ('notes', 'create,update,view'),
  ('online_stock', 'create,view'),
  ('party_notes', 'cancel,create,print,view'),
  ('payroll', 'approve,create,print,view'),
  ('pos', 'create,view'),
  ('pricing', 'export,print,update,view'),
  ('products', 'create,print,update,view'),
  ('profit_loss', 'print,view'),
  ('purchase_orders', 'approve,cancel,create,print,update,view'),
  ('purchases', 'approve,create,update,view'),
  ('reports', 'export,print,view'),
  ('requests', 'approve,create,view'),
  ('returns', 'create,view'),
  ('roles', 'create,update,view'),
  ('sales_chart', 'view'),
  ('sales_orders', 'cancel,create,print,update,view'),
  ('sales', 'approve,print,view'),
  ('settings', 'create,update,view'),
  ('shifts', 'approve,create,view'),
  ('sod', 'view'),
  ('stock_adjustments', 'approve,create,view'),
  ('stock_counts', 'approve,create,update,view'),
  ('supplier_bills', 'approve,cancel,create,view'),
  ('suppliers', 'create,update,view'),
  ('taxes', 'create,update,view'),
  ('transfers', 'approve,cancel,create,update,view'),
  ('users', 'create,update,view'),
  ('vat_returns', 'cancel,create,view'),
  ('vouchers', 'approve,cancel,create,print,view'),
  ('wholesale', 'view'),
  ('zakat', 'cancel,create,view')
   ) k(module, actions) where k.module = p.module and p.action = any (string_to_array(k.actions, ',')));

-- 2) أدوار ثابتة في الكود كانت تتجاوز المصفوفة ────────────────────────────
-- الأرباح والخسائر (افتراضياً: مدير النظام والمحاسب)
delete from public.role_permissions rp using public.roles r, public.permissions pm
 where r.id = rp.role_id and pm.id = rp.permission_id and pm.module = 'profit_loss' and r.code not in ('super_admin', 'accountant');
create or replace function public.can_see_profit() returns boolean
language sql stable security definer set search_path = public as $$
  select public.has_permission('profit_loss', 'view') $$;

-- تجاوز سقف الخصم (افتراضياً: مدير النظام والإدارة الرئيسية)
delete from public.role_permissions rp using public.roles r, public.permissions pm
 where r.id = rp.role_id and pm.id = rp.permission_id and pm.module = 'discounts' and r.code not in ('super_admin', 'head_office');
do $$
declare f regprocedure; v text;
begin
  foreach f in array array['public.fn_create_sale(jsonb)'::regprocedure, 'public.trg_sod_pos_discount()'::regprocedure] loop
    v := pg_get_functiondef(f);
    if position('public.is_discount_manager()' in v) = 0 then
      if position('has_permission(''discounts''' in v) = 0 then raise exception 'patch 59: % changed', f; end if;
    else execute replace(v, 'public.is_discount_manager()', 'public.has_permission(''discounts'', ''approve'')'); end if;
  end loop;
end $$;

-- استلام التحويل: من يملك «تعديل التحويلات» في الموقع المستلم نفسه. الإدارة والمحاسب لا يستلمون (فصل المهام)
create or replace function public.internal_can_receive_at(p_branch uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select p_branch is not null and public.has_permission('transfers', 'update') and coalesce(case
    when public.auth_role_code() in ('super_admin', 'head_office', 'accountant') then false
    when public.auth_role_code() = 'warehouse_manager' then exists (select 1 from public.branches b where b.id = p_branch)
    else p_branch = public.auth_branch_id()
         or exists (select 1 from public.branches k where k.id = p_branch and k.is_kiosk and k.parent_branch_id = public.auth_branch_id()) end, false)
$$;

-- 3) الإلغاء ──────────────────────────────────────────────────────────────
-- المصروف: «إلغاء» للإلغاء و«تعديل» لغيره (كانت خانة الإلغاء تُظهر الزر فقط ويرفضه الخادم دون «تعديل»، والعكس)
drop policy if exists upd on public.expenses;
create policy upd on public.expenses for update to authenticated
  using (((select public.has_permission('expenses', 'update')) or (select public.has_permission('expenses', 'cancel')))
         and branch_id = any ((select public.my_branch_ids())::uuid[]))
  with check (branch_id = any ((select public.my_branch_ids())::uuid[])
         and case when status::text = 'cancelled' then (select public.has_permission('expenses', 'cancel')) else (select public.has_permission('expenses', 'update')) end);

-- عرض السعر وأمر البيع: الإلغاء بصلاحية «إلغاء»
do $$
declare v text := pg_get_functiondef((select oid from pg_proc where proname = 'fn_set_sales_order_status' and pronamespace = 'public'::regnamespace));
  v_old text := 'if not public.has_permission(''sales_orders'',''update'') then';
begin
  if position('''cancel''' in v) > 0 then return; end if;
  if position(v_old in v) = 0 then raise exception 'patch 59: fn_set_sales_order_status changed'; end if;
  execute replace(v, v_old, 'if not public.has_permission(''sales_orders'', case when p_status::text = ''cancelled'' then ''cancel'' else ''update'' end) then');
end $$;

revoke all on function public.can_see_profit() from public, anon;
grant execute on function public.can_see_profit() to authenticated, service_role;

-- 4) صلاحية الحضور/الإجازات/العهد/السندات كانت تفتح شاشة فارغة لمن لا يملك «الموظفون»: السياسة تقرأ جدول الموظفين بصلاحية المستخدم نفسه
create or replace function public.internal_my_employee_ids() returns uuid[]
language sql stable security definer set search_path = public as $$
  select coalesce(array_agg(id), '{}') from public.employees where branch_id = any (public.my_branch_ids()) $$;

drop policy if exists sel on public.attendance;
create policy sel on public.attendance for select to authenticated
  using (employee_id = (select employee_id from public.profiles where id = (select auth.uid()))
      or ((select public.has_permission('attendance', 'view')) and employee_id = any ((select public.internal_my_employee_ids())::uuid[])));
drop policy if exists sel on public.leave_requests;
create policy sel on public.leave_requests for select to authenticated
  using (employee_id = (select employee_id from public.profiles where id = (select auth.uid()))
      or ((select public.has_permission('leaves', 'view')) and employee_id = any ((select public.internal_my_employee_ids())::uuid[])));

-- أسماء موظفي مواقع المستخدم فقط (بلا راتب ولا هاتف) لمن يملك قسماً يحتاج اختيار موظف أو عرض اسمه
create or replace function public.fn_employee_names() returns table (id uuid, full_name text, branch_id uuid, branch_name text, active boolean)
language sql stable security definer set search_path = public as $$
  select e.id, btrim(e.full_name), e.branch_id, b.name, e.status = 'active'
    from public.employees e left join public.branches b on b.id = e.branch_id
   where e.id = (select employee_id from public.profiles where id = auth.uid())
      or (e.branch_id = any (public.my_branch_ids())
     and exists (select 1 from (values ('employees'), ('attendance'), ('leaves'), ('complaints'), ('custody'), ('vouchers'), ('commissions'), ('payroll'), ('expenses'), ('sales'), ('accounting'), ('users'), ('reports')) m(c)
                  where public.has_permission(m.c, 'view') or public.has_permission(m.c, 'create')))
   order by 2 $$;
revoke all on function public.internal_my_employee_ids(), public.fn_employee_names() from public, anon;
grant execute on function public.internal_my_employee_ids(), public.fn_employee_names() to authenticated, service_role;

-- أرصدة الإجازات: كانت فارغة أيضاً لمن يملك «الإجازات» دون «الموظفون»
create or replace view public.v_leave_balance with (security_invoker = true) as
select e.id as employee_id, e.full_name, e.branch_id, lt.id as leave_type_id, lt.name as leave_type, lt.is_paid, lt.annual_days,
       coalesce(u.used, 0) as used_days, lt.annual_days - coalesce(u.used, 0) as remaining_days
  from public.fn_employee_names() e
  cross join public.leave_types lt
  left join lateral (
    select sum(lr.days) as used from public.leave_requests lr
     where lr.employee_id = e.id and lr.leave_type_id = lt.id and lr.status = 'approved'
       and extract(year from lr.from_date) = extract(year from current_date)) u on true
 where e.active and lt.is_active 
   and ((select public.has_permission('leaves', 'view')) or e.id = (select employee_id from public.profiles where id = (select auth.uid())));

-- 5) إعدادات كانت شكلية أو ناقصة الفرض ─────────────────────────────────────
-- «السماح بالبيع الآجل» كان يُخفي الزر فقط ولا يمنعه الخادم (البيع المحفوظ دون اتصال قبل الإيقاف يُقبل)
do $$
declare v text := pg_get_functiondef('public.fn_create_sale(jsonb)'::regprocedure);
  v_old text := 'if v_remaining > 0 and v_customer is null then raise exception ''CUSTOMER_REQUIRED_FOR_CREDIT''; end if;';
begin
  if position('CREDIT_SALES_DISABLED' in v) > 0 then return; end if;
  if position(v_old in v) = 0 then raise exception 'patch 59: fn_create_sale changed'; end if;
  execute replace(v, v_old, v_old || '
  if v_remaining > 0 and v_offline is null and not coalesce((select (value ->> ''value'')::boolean from public.settings where key = ''sales.allow_credit'' and branch_id is null), true) then
    raise exception ''CREDIT_SALES_DISABLED'';
  end if;');
end $$;

-- «الخروج عند الخمول» لمدير النظام فقط (كان القيد في الشاشة وحدها)، ومواعيد الدوام بصيغة صحيحة
do $$
declare v text := pg_get_functiondef('public.trg_settings_admin_only()'::regprocedure);
  v_old text := 'if k in (''tax.prices_include'', ''tax.pos_payments'') and';
begin
  if position('security.idle_logout' in v) > 0 then return; end if;
  if position(v_old in v) = 0 then raise exception 'patch 59: trg_settings_admin_only changed'; end if;
  execute replace(v, v_old, 'if tg_op <> ''DELETE'' and k = ''hr.work_start'' then perform (new.value ->> ''value'')::time; end if;
  if tg_op <> ''DELETE'' and k = ''hr.work_hours'' and not coalesce((new.value ->> ''value'')::numeric between 1 and 24, false) then raise exception ''INVALID_VALUE''; end if;
  if k in (''tax.prices_include'', ''tax.pos_payments'', ''security.idle_logout'') and');
end $$;

-- من يملك «تعديل الإعدادات» يحفظ الإعداد حتى لو لم يُحفظ من قبل (كان أول حفظ يُرفض دون «إضافة»)
drop policy if exists ins on public.settings;
create policy ins on public.settings for insert to authenticated with check ((select public.has_permission('settings', 'update')));
drop policy if exists ins on public.company_profile;
create policy ins on public.company_profile for insert to authenticated with check ((select public.has_permission('settings', 'update')));

-- فصل المهام: «مبلغ بيع كبير» و«دفعة مورد كبيرة» كانا شكليين: المفتاح في الشاشة يكتب في sod_policies والمنع يقرأ إعداداً قديماً لا شاشة له (قيمته صفر دائماً)
create or replace function public.trg_large_amount() returns trigger
language plpgsql security definer set search_path = public as $$
declare pol public.sod_policies%rowtype; v_amt numeric; v_key text;
begin
  if auth.uid() is null or public.internal_sod_bypassed() or public.is_large_amount_role() then return new; end if;
  if tg_table_name = 'sales_invoices' then
    v_key := 'sale_large'; v_amt := new.total;
    if tg_op = 'UPDATE' and new.total is not distinct from old.total then return new; end if;
  else
    v_key := 'payment_large'; v_amt := new.amount;
  end if;
  select * into pol from public.sod_policies where key = v_key;
  if found and pol.enabled and coalesce(v_amt, 0) > pol.threshold then raise exception 'LARGE_AMOUNT_ROLE: %', pol.threshold; end if;
  return new;
end $$;
drop trigger if exists large_amount on public.purchase_invoices;   -- للشراء قاعدته «فاتورة شراء» بالاعتماد
delete from public.settings where key in ('sod.large_sale_threshold', 'sod.large_payment_threshold', 'sod.large_purchase_threshold');

-- 6) مهلة الاستعلام: السيرفر الجديد عاد إلى 8 ثوانٍ الافتراضية فتوقف النسخ الاحتياطي مع نمو البيانات. المعتمد في patch_31 هو 20 ثانية
alter role authenticated set statement_timeout = '20s';
alter function public.fn_backup_export(text) set statement_timeout = '10min';
do $$
declare f regprocedure;
begin
  for f in select oid::regprocedure from pg_proc where pronamespace = 'public'::regnamespace
            and proname in ('fn_backup_restore_chunk', 'fn_backup_restore_apply', 'fn_backup_restore_cancel', 'fn_integrity_check_run') loop
    execute format('alter function %s set statement_timeout = ''10min''', f);
  end loop;
end $$;
notify pgrst, 'reload config';
