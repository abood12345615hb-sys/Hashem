-- ═════════════════════════════════════════════════════════════════════════
-- patch 53
--  1) المصروف: خيار «خصم من مبيعات اليوم» (للنقد فقط) واسم الموظف المستفيد (العمولات)
--  2) تقرير المبيعات والمصروفات وصافي الصندوق — يومي وشهري، لكل فرع وبوث (بتوقيت عُمان)
--  3) منتجات بدون سعر (أكياس، بوكسات): تُشترى وتُحوَّل وتُباع وتُجرد كغيرها، بلا سعر ولا تكلفة ولا قيود
--  لا يغيّر أي مستند سابق، ولا القيود المحاسبية، ولا رصيد الصندوق أو الورديات.
-- ═════════════════════════════════════════════════════════════════════════

-- 1) المصروفات ─────────────────────────────────────────────────────────────
alter table public.expenses add column if not exists deduct_from_sales boolean not null default false;
alter table public.expenses add column if not exists beneficiary_employee_id uuid references public.employees(id);
create index if not exists idx_expenses_beneficiary on public.expenses (beneficiary_employee_id) where beneficiary_employee_id is not null;
comment on column public.expenses.deduct_from_sales is 'يُخصم من صافي صندوق يوم المصروف في تقرير المبيعات والمصروفات. لا أثر له على القيود أو الورديات';

create or replace function public.trg_expense_deduct_cash_only() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.deduct_from_sales and not exists (select 1 from public.payment_methods where id = new.payment_method_id and is_cash) then
    raise exception 'DEDUCT_CASH_ONLY';
  end if;
  return new;
end $$;
revoke all on function public.trg_expense_deduct_cash_only() from public, anon, authenticated;
drop trigger if exists deduct_cash_only on public.expenses;
create trigger deduct_cash_only before insert or update of deduct_from_sales, payment_method_id on public.expenses
  for each row when (new.deduct_from_sales) execute function public.trg_expense_deduct_cash_only();

CREATE OR REPLACE FUNCTION public.fn_sod_insert(p jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_kind text := p ->> 'kind'; r jsonb := coalesce(p -> 'row', '{}'::jsonb);
  v_tbl text; v_perm text; v_key text; v_allowed text[]; v_cols text; v_vals text; v_id uuid; v__sod jsonb;
  v_branch uuid := nullif(r ->> 'branch_id', '')::uuid;
begin
  if v_kind = 'expense' then
    v_tbl := 'expenses'; v_perm := 'expenses'; v_key := 'expense';
    v_allowed := array['branch_id','category_id','amount','expense_date','payment_method_id','description','attachment_url','responsible_employee_id','cost_center_id','shift_id','deduct_from_sales','beneficiary_employee_id'];
  elsif v_kind = 'loss' then
    v_tbl := 'damaged_items'; v_perm := 'damaged';
    v_key := case when r ->> 'loss_type' in ('stolen', 'other') then 'loss_theft' else 'loss_damage' end;
    v_allowed := array['branch_id','product_id','qty','reason','loss_type','damaged_at'];
  else
    raise exception 'INVALID_ITEM';
  end if;
  if not public.has_permission(v_perm, 'create') then raise exception 'FORBIDDEN'; end if;
  if v_branch is null or not public.can_access_branch(v_branch) then raise exception 'FORBIDDEN_BRANCH'; end if;

  v__sod := public.internal_sod_gate(v_key, 'fn_sod_insert', p, v_branch);
  if v__sod is not null then return v__sod; end if;

  select string_agg(quote_ident(c.column_name), ', ' order by c.ordinal_position),
         string_agg(format('($1 ->> %L)::%s', c.column_name, c.udt_name), ', ' order by c.ordinal_position)
    into v_cols, v_vals
    from information_schema.columns c
   where c.table_schema = 'public' and c.table_name = v_tbl and c.column_name = any (v_allowed) and r ? c.column_name;
  perform set_config('app.sod_bypass', 'on', true);
  execute format('insert into public.%I (%s) values (%s) returning id', v_tbl, v_cols, v_vals) into v_id using r;
  perform set_config('app.sod_bypass', '', true);
  return jsonb_build_object('id', v_id);
end $function$;

-- أسماء الموظفين لخانة العمولة: حسابات البوثات تسجّل المصروف ولا تملك صلاحية شاشة الموظفين (الاسم فقط، وفي فروع المستخدم)
create or replace function public.fn_expense_employees() returns table(id uuid, full_name text)
language sql stable security definer set search_path = public as $$
  select e.id, btrim(e.full_name) from public.employees e
   where public.has_permission('expenses', 'create') and e.status = 'active'
     and e.branch_id = any ((public.my_branch_ids())::uuid[])
   order by 2;
$$;
revoke all on function public.fn_expense_employees() from public, anon;
grant execute on function public.fn_expense_employees() to authenticated, service_role;

-- 2) التقرير ───────────────────────────────────────────────────────────────
-- صافي الصندوق = المبيعات النقدية − المرتجعات النقدية ± فرق الاستبدال النقدي − المصروفات المخصومة.
-- يعيد jsonb (صفاً واحداً) حتى لا يقتطعه حد الألف صف في الواجهة.
create or replace function public.fn_sales_expense_report(p_from date, p_to date, p_branch uuid default null, p_monthly boolean default false)
returns jsonb language plpgsql stable security definer set search_path = public as $$
declare v_a timestamptz := p_from::timestamp at time zone 'Asia/Muscat';
        v_b timestamptz := (p_to + 1)::timestamp at time zone 'Asia/Muscat';
        v_ids uuid[]; v_out jsonb;
begin
  if not (public.has_permission('reports', 'view') and public.has_permission('expenses', 'view')) then raise exception 'FORBIDDEN'; end if;
  if p_from is null or p_to is null or p_to < p_from or p_to - p_from > 1830 then raise exception 'INVALID_PERIOD'; end if;
  if p_branch is not null and not public.can_access_branch(p_branch) then raise exception 'FORBIDDEN_BRANCH'; end if;
  v_ids := case when p_branch is not null then array[p_branch] else (public.my_branch_ids())::uuid[] end;

  with ev as (
    select si.branch_id, (si.invoice_date at time zone 'Asia/Muscat')::date as d, 1 as invoices, si.total as sales,
           coalesce((select sum(sp.amount) from public.sales_payments sp join public.payment_methods pm on pm.id = sp.payment_method_id
                      where sp.invoice_id = si.id and pm.is_cash), 0) as cash_sales,
           0::numeric as cash_returns, 0::numeric as exchange_cash, 0::numeric as expenses, 0::numeric as deducted
      from public.sales_invoices si
     where si.status <> 'cancelled' and si.branch_id = any (v_ids) and si.invoice_date >= v_a and si.invoice_date < v_b
    union all
    select sr.branch_id, (sr.return_date at time zone 'Asia/Muscat')::date, 0, 0, 0, sr.refund_amount - coalesce(sr.credit_amount, 0), 0, 0, 0
      from public.sales_returns sr join public.payment_methods pm on pm.id = sr.refund_method_id and pm.is_cash
     where sr.status = 'posted' and sr.branch_id = any (v_ids) and sr.return_date >= v_a and sr.return_date < v_b
    union all
    select x.branch_id, (x.created_at at time zone 'Asia/Muscat')::date, 0, 0, 0, 0, x.difference, 0, 0
      from public.exchanges x join public.payment_methods pm on pm.id = x.settlement_method_id and pm.is_cash
     where x.status = 'posted' and x.difference <> 0 and x.branch_id = any (v_ids) and x.created_at >= v_a and x.created_at < v_b
    union all
    select e.branch_id, e.expense_date, 0, 0, 0, 0, 0, e.amount, case when e.deduct_from_sales then e.amount else 0 end
      from public.expenses e
     where e.status = 'posted' and e.branch_id = any (v_ids) and e.expense_date between p_from and p_to
  ), g as (
    select case when p_monthly then date_trunc('month', d)::date else d end as day, branch_id,
           sum(invoices) as invoices, sum(sales) as sales, sum(cash_sales) as cash_sales, sum(cash_returns) as cash_returns,
           sum(exchange_cash) as exchange_cash, sum(expenses) as expenses, sum(deducted) as deducted
      from ev group by 1, 2
  )
  select coalesce(jsonb_agg(jsonb_build_object('day', g.day, 'month', to_char(g.day, 'MM/YYYY'), 'branch', btrim(b.name),
           'invoices', g.invoices, 'sales', g.sales, 'cash_sales', g.cash_sales, 'cash_returns', g.cash_returns,
           'exchange_cash', g.exchange_cash, 'expenses', g.expenses, 'deducted', g.deducted,
           'net_box', g.cash_sales - g.cash_returns + g.exchange_cash - g.deducted) order by g.day, b.name), '[]'::jsonb)
    into v_out from g join public.branches b on b.id = g.branch_id;
  return v_out;
end $$;
revoke all on function public.fn_sales_expense_report(date, date, uuid, boolean) from public, anon;
grant execute on function public.fn_sales_expense_report(date, date, uuid, boolean) to authenticated, service_role;

-- 3) منتجات بدون سعر ────────────────────────────────────────────────────────
alter table public.products add column if not exists no_price boolean not null default false;
grant select (no_price) on public.products to authenticated;
comment on column public.products.no_price is 'أكياس وبوكسات ونحوها: كل إجراءات المخزون كغيرها، بلا سعر أو تكلفة';

create or replace function public.trg_product_no_price() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'UPDATE' and not old.no_price
     and exists (select 1 from public.stock_balances where product_id = new.id and qty_on_hand > 0 and avg_cost > 0) then
    raise exception 'NO_PRICE_HAS_STOCK';
  end if;
  new.cost_price := 0; new.wholesale_price := 0; new.retail_price := 0;
  return new;
end $$;
drop trigger if exists no_price on public.products;
create trigger no_price before insert or update on public.products
  for each row when (new.no_price) execute function public.trg_product_no_price();

-- لا يُقبل سعر أو خصم على منتج بدون سعر في أي مستند (يمنع دخوله الحسابات بالخطأ)
create or replace function public.trg_no_price_line() returns trigger
language plpgsql security definer set search_path = public as $$
declare j jsonb := to_jsonb(new); v_name text;
begin
  if coalesce((j ->> 'unit_price')::numeric, 0) = 0 and coalesce((j ->> 'unit_cost')::numeric, 0) = 0
     and coalesce((j ->> 'discount')::numeric, 0) = 0
     and coalesce((j ->> 'retail_price')::numeric, 0) = 0 and coalesce((j ->> 'wholesale_price')::numeric, 0) = 0 then
    return new;
  end if;
  select name into v_name from public.products where id = new.product_id and no_price;
  if found then raise exception 'NO_PRICE_PRODUCT: %', btrim(v_name); end if;
  return new;
end $$;
revoke all on function public.trg_product_no_price() from public, anon, authenticated;
revoke all on function public.trg_no_price_line() from public, anon, authenticated;
do $$ declare r text; begin
  foreach r in array array['sales_invoice_items', 'purchase_invoice_items', 'exchange_items', 'sales_order_items', 'purchase_order_items', 'stock_layers'] loop
    execute format('drop trigger if exists no_price_line on public.%I', r);
    execute format('create trigger no_price_line before insert or update on public.%I for each row execute function public.trg_no_price_line()', r);
  end loop; end $$;

-- فاتورة شراء كل أصنافها بدون سعر: لا شيء عليها، فلا تظهر «غير مدفوعة»
create or replace function public.trg_purchase_zero_paid() returns trigger
language plpgsql set search_path = public as $$ begin new.payment_status := 'paid'; return new; end $$;
revoke all on function public.trg_purchase_zero_paid() from public, anon, authenticated;
drop trigger if exists zero_paid on public.purchase_invoices;
create trigger zero_paid before update on public.purchase_invoices
  for each row when (new.status = 'posted' and new.total = 0 and new.remaining = 0 and new.payment_status = 'unpaid')
  execute function public.trg_purchase_zero_paid();

-- «الأكثر مبيعاً»: للعطور والمنتجات المسعّرة، فلا تتصدّره الأكياس
create or replace view public.v_top_products with (security_invoker = true) as
 select si.branch_id, sii.product_id, p.name as product_name,
    sum(sii.qty) as qty_sold,
    sum(sii.line_total) as revenue,
    (sum(sii.line_total) - max(c.cost_total)) as gross_margin
   from public.sales_invoice_items sii
     join public.sales_invoices si on si.id = sii.invoice_id and si.status <> 'cancelled'::public.sale_status and si.invoice_date >= (now() - '30 days'::interval)
     join public.products p on p.id = sii.product_id and not p.no_price
     left join public.internal_sales_cost_totals_since((now() - '30 days'::interval)) c(branch_id, product_id, cost_total) on c.branch_id = si.branch_id and c.product_id = sii.product_id
  group by si.branch_id, sii.product_id, p.name;

notify pgrst, 'reload schema';
