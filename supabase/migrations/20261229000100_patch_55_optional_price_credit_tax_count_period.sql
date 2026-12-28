-- ═════════════════════════════════════════════════════════════════════════
-- patch 55
--  1) سعر البيع اختياري لأي منتج: بلا سعر = يظهر في الفاتورة بسعر 0 ويُباع مجاناً، مع بقاء تكلفته وسعر جملته.
--     يحل محل «منتج بدون سعر» (patch 53)، ويُحذف الصنفان «أكياس» و«بوكسات» المضافان معه
--  2) مدير المخزون: عرض وإدخال سعر الشراء وسعر الجملة
--  3) البيع الآجل: ضريبة المتبقي تُضاف عند التحصيل من العميل (نقداً أو تحويلاً أو شبكة)
--  4) الجرد: فترة من تاريخ إلى تاريخ، وحركة كل منتج فيها مع التالف
--  لا يغيّر أي فاتورة أو قيد أو رصيد سابق.
-- ═════════════════════════════════════════════════════════════════════════

-- 1) سعر البيع الاختياري ───────────────────────────────────────────────────
do $$ declare r text; begin
  foreach r in array array['sales_invoice_items', 'purchase_invoice_items', 'exchange_items', 'sales_order_items', 'purchase_order_items', 'stock_layers'] loop
    execute format('drop trigger if exists no_price_line on public.%I', r);
  end loop; end $$;
drop function if exists public.trg_no_price_line();

update public.products set no_price = false where no_price;

-- التطبيقات المثبّتة (حتى 9.5.8) ما زالت ترسل no_price مع أسعار صفرية: يُحفظ المنتج عادياً بسعر بيع 0
create or replace function public.trg_product_no_price() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.no_price := false;
  return new;
end $$;
comment on column public.products.no_price is 'غير مستخدم منذ patch 55 (سعر البيع اختياري لأي منتج) — باقٍ لتوافق التطبيقات المثبّتة';

delete from public.products p
 where p.id in ('cf254e7d-01b4-4853-9470-d70bb6dd69ed', '88dec536-ca18-4cba-9eea-48f7006cccae')
   and not exists (select 1 from public.stock_movements m where m.product_id = p.id)
   and not exists (select 1 from public.sales_invoice_items m where m.product_id = p.id)
   and not exists (select 1 from public.purchase_invoice_items m where m.product_id = p.id);

-- «الأكثر مبيعاً»: لما له إيراد، فلا تتصدّره المنتجات المجانية
create or replace view public.v_top_products with (security_invoker = true) as
 select si.branch_id, sii.product_id, p.name as product_name,
    sum(sii.qty) as qty_sold,
    sum(sii.line_total) as revenue,
    (sum(sii.line_total) - max(c.cost_total)) as gross_margin
   from public.sales_invoice_items sii
     join public.sales_invoices si on si.id = sii.invoice_id and si.status <> 'cancelled'::public.sale_status and si.invoice_date >= (now() - '30 days'::interval)
     join public.products p on p.id = sii.product_id
     left join public.internal_sales_cost_totals_since((now() - '30 days'::interval)) c(branch_id, product_id, cost_total) on c.branch_id = si.branch_id and c.product_id = sii.product_id
  group by si.branch_id, sii.product_id, p.name
 having sum(sii.line_total) > 0;

-- 2) مدير المخزون ──────────────────────────────────────────────────────────
insert into public.role_permissions (role_id, permission_id)
select r.id, p.id from public.roles r, public.permissions p
 where r.code = 'warehouse_manager' and p.action = 'view' and p.module in ('costs', 'wholesale')
on conflict do nothing;

-- 3) ضريبة البيع الآجل عند التحصيل ──────────────────────────────────────────
alter table public.sales_invoices add column if not exists credit_tax_rate numeric(9,6) not null default 0;
comment on column public.sales_invoices.credit_tax_rate is 'نسبة الضريبة التي تُضاف على المتبقي (الآجل) عند تحصيله. 0 = لا ضريبة عند التحصيل';
alter table public.customer_payments add column if not exists tax_amount numeric(15,3) not null default 0;
comment on column public.customer_payments.tax_amount is 'الضريبة ضمن المبلغ المحصّل (يحسبها الخادم)';

create or replace function public.internal_pos_credit_tax() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select (value ->> 'credit')::boolean from public.settings where key = 'tax.pos_payments' and branch_id is null), true)
$$;

-- توزيع مبلغ محصّل على فواتير العميل الآجلة (الأقدم أولاً، أو فاتورة محددة): المبلغ شامل ضريبته
create or replace function public.internal_collect_plan(p_customer uuid, p_invoice uuid, p_amount numeric)
returns table(invoice_id uuid, take numeric, tax numeric)
language plpgsql security definer set search_path = public as $$
declare r record; v_left numeric := round(coalesce(p_amount, 0), 3); v_full numeric;
begin
  for r in select i.id, i.remaining, i.credit_tax_rate as rate from public.sales_invoices i
            where case when p_invoice is not null then i.id = p_invoice else i.customer_id = p_customer end
              and i.status <> 'cancelled' and coalesce(i.remaining, 0) > 0
            order by i.invoice_date, i.invoice_no
            for update
  loop
    exit when v_left <= 0.0005;
    v_full := round(r.remaining * r.rate / 100, 3);
    invoice_id := r.id;
    take := least(v_left, r.remaining + v_full);
    tax := case when take >= r.remaining + v_full then v_full else round(take * r.rate / (100 + r.rate), 3) end;
    v_left := v_left - take;
    return next;
  end loop;
end $$;

create or replace function public.trg_customer_payment_tax() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.tax_amount := 0;
  if nullif(new.currency_code, public.internal_base_currency()) is null then
    select coalesce(sum(t.tax), 0) into new.tax_amount from public.internal_collect_plan(new.customer_id, new.invoice_id, new.amount) t;
  end if;
  return new;
end $$;
drop trigger if exists credit_tax on public.customer_payments;
create trigger credit_tax before insert on public.customer_payments
  for each row execute function public.trg_customer_payment_tax();

create or replace function public.trg_customer_payment_apply() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_inv public.sales_invoices%rowtype; r record; v_bypass text;
begin
  if new.invoice_id is not null then
    select * into v_inv from public.sales_invoices where id = new.invoice_id for update;
    if not found or v_inv.status = 'cancelled' then raise exception 'INVALID_INVOICE'; end if;
    if new.amount > v_inv.remaining + (case when new.tax_amount > 0 then round(v_inv.remaining * v_inv.credit_tax_rate / 100, 3) else 0 end) then
      raise exception 'PAYMENT_EXCEEDS_REMAINING';
    end if;
  end if;

  if new.tax_amount = 0 then  -- لا ضريبة على هذا التحصيل: كما كان
    if new.invoice_id is not null then
      update public.sales_invoices
         set paid_amount = paid_amount + new.amount,
             remaining = remaining - new.amount
       where id = new.invoice_id;
      insert into public.payment_allocations (source_table, source_id, doc_table, doc_id, amount, is_auto)
      values ('customer_payments', new.id, 'sales_invoices', new.invoice_id, new.amount, false);
    else
      perform public.internal_allocate_customer(new.customer_id, new.amount, 'customer_payments', new.id);
    end if;
  else
    -- إضافة الضريبة ليست بيعاً جديداً، فلا يوقفها حد «البيع الكبير»
    v_bypass := coalesce(current_setting('app.sod_bypass', true), '');
    perform set_config('app.sod_bypass', 'on', true);
    for r in select * from public.internal_collect_plan(new.customer_id, new.invoice_id, new.amount) loop
      update public.sales_invoices
         set paid_amount = coalesce(paid_amount, 0) + r.take,
             remaining = greatest(remaining - (r.take - r.tax), 0),
             tax_amount = tax_amount + r.tax,
             total = total + r.tax
       where id = r.invoice_id;
      if r.tax > 0 then  -- توزيع ضريبة الفاتورة على بنودها بنفس طريقة البيع (يعتمد عليها المرتجع)
        update public.sales_invoice_items s
           set tax_amount = t.tax, line_total = round(s.qty * s.unit_price - s.discount, 3) + t.tax
          from (select q.id, q.tax + case when q.rn = 1 then q.total_tax - sum(q.tax) over () else 0 end as tax
                  from (select i.id, h.tax_amount as total_tax,
                               round(h.tax_amount * (i.qty * i.unit_price - i.discount) * i.tax_rate
                                     / nullif(sum((i.qty * i.unit_price - i.discount) * i.tax_rate) over (), 0), 3) as tax,
                               row_number() over (order by (i.qty * i.unit_price - i.discount) * i.tax_rate desc, i.id) as rn
                          from public.sales_invoice_items i join public.sales_invoices h on h.id = i.invoice_id
                         where i.invoice_id = r.invoice_id) q) t
         where s.id = t.id;
      end if;
      insert into public.payment_allocations (source_table, source_id, doc_table, doc_id, amount, is_auto)
      values ('customer_payments', new.id, 'sales_invoices', r.invoice_id, r.take, new.invoice_id is null);
    end loop;
    perform set_config('app.sod_bypass', v_bypass, true);
  end if;

  insert into public.cash_transactions (branch_id, shift_id, payment_method_id, tx_type, direction, amount, ref_type, ref_id)
  values (new.branch_id, new.shift_id, new.payment_method_id, 'collection', 'in', new.amount, 'customer_payments', new.id);
  return new;
end $$;

CREATE OR REPLACE FUNCTION public.internal_post_customer_payment(p_pay uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  c public.customer_payments%rowtype; v_base text := public.internal_base_currency();
  v_cur text; v_mcur text; v_book numeric; v_ar numeric; v_diff numeric; v_lines jsonb;
begin
  select * into c from public.customer_payments where id = p_pay;
  if not found then return; end if;
  v_cur := nullif(c.currency_code, v_base);
  if v_cur is null or c.amount_fc is null then
    v_lines := jsonb_build_array(
      public.internal_line(public.internal_method_acc(c.payment_method_id), c.amount, 0, c.branch_id),
      public.internal_line(public.internal_acc('receivables'), 0, c.amount - c.tax_amount, c.branch_id, null, 'customer', c.customer_id),
      public.internal_line(public.internal_acc('vat_output'), 0, c.tax_amount, c.branch_id, 'ضريبة تحصيل آجل'));
  else
    v_book := public.internal_party_book_rate('customer', c.customer_id, v_cur, c.paid_at::date);
    v_ar := round(c.amount_fc * v_book, 3);
    v_diff := c.amount - v_ar;
    select nullif(currency_code, v_base) into v_mcur from public.payment_methods where id = c.payment_method_id;
    v_lines := jsonb_build_array(
      case when v_mcur = v_cur
        then public.internal_line_fc(public.internal_method_acc(c.payment_method_id), c.amount, 0, c.branch_id, null, null, null,
                                     v_cur, c.amount_fc, c.exchange_rate)
        else public.internal_line(public.internal_method_acc(c.payment_method_id), c.amount, 0, c.branch_id) end,
      public.internal_line_fc(public.internal_acc('receivables'), 0, v_ar, c.branch_id, null, 'customer', c.customer_id, v_cur, -c.amount_fc, v_book));
    if v_diff > 0 then
      v_lines := v_lines || public.internal_line(public.internal_acc('fx_gain'), 0, v_diff, c.branch_id, 'فرق عملة محقق');
    elsif v_diff < 0 then
      v_lines := v_lines || public.internal_line(public.internal_acc('fx_loss'), -v_diff, 0, c.branch_id, 'فرق عملة محقق');
    end if;
  end if;
  perform public.internal_post_je('customer_payments', p_pay::text, 'collect', c.paid_at::date, c.branch_id, 'تحصيل من عميل', v_lines);
end $function$;

CREATE OR REPLACE FUNCTION public.fn_create_sale(p jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_official numeric; v_offgross numeric := 0; v_maxpct numeric; v_posdisc jsonb; v_posmode text; v_floor numeric;
  v_uid uuid := auth.uid();
  v_shift public.shifts%rowtype;
  v_prof public.profiles%rowtype;
  v_inv uuid; v_inv_no text;
  it jsonb; pay jsonb;
  v_prod public.products%rowtype; v_bal public.stock_balances%rowtype;
  v_qty numeric; v_price numeric; v_disc numeric; v_rate numeric; v_net numeric; v_tax numeric;
  v_subtotal numeric := 0; v_discount numeric := 0; v_taxtotal numeric := 0;
  v_header_disc numeric := coalesce((p ->> 'discount')::numeric, 0);
  v_total numeric; v_paid numeric := 0; v_received numeric := 0; v_amt numeric; v_recv numeric;
  v_customer uuid := nullif(p ->> 'customer_id', '')::uuid;
  v_change numeric; v_remaining numeric; v_lotcost numeric;
  v_client uuid := nullif(p ->> 'client_ref', '')::uuid;
  v_offline timestamptz := nullif(p ->> 'offline_created_at', '')::timestamptz;
  v_order uuid := nullif(p ->> 'sales_order_id', '')::uuid;
  v_base text := public.internal_base_currency(); v_pcur text; v_mcur text; v_pfc numeric; v_prate numeric;
  x record;
  v_gross numeric := 0; v_linedisc numeric := 0; v_factor numeric;
  v_cname text := nullif(btrim(coalesce(p ->> 'customer_name', '')), '');
  v_cphone text := nullif(regexp_replace(coalesce(p ->> 'customer_phone', ''), '[^0-9+]', '', 'g'), '');
  v_curphone text;
  v_ptype text; v_needs_customer boolean := false;
  v_incl boolean := public.internal_prices_include_tax();
  v_ontop boolean := coalesce((p ->> 'tax_on_top')::boolean, false);
  v_card boolean; v_cardpaid numeric := 0; v_ratesum numeric := 0; v_netsum numeric := 0; v_eff numeric;
  v_types text[] := public.internal_pos_tax_types(); v_sent text[]; v_all boolean; v_credrate numeric := 0;
begin
  v_card := v_ontop or v_incl;
  -- الجهاز يحسب بالإعداد المحفوظ لديه: إن تغيّر الإعداد يُرفض البيع ليُعاد الحساب، أما بيع تمّ دون اتصال فيُعتمد كما دُفع
  if v_ontop and jsonb_typeof(p -> 'tax_types') = 'array' then
    select array_agg(tt.v) into v_sent from jsonb_array_elements_text(p -> 'tax_types') as tt(v) where tt.v in ('bank', 'cash', 'transfer');
    v_sent := coalesce(v_sent, '{}');
    if not (v_sent @> v_types and v_types @> v_sent) then
      if v_offline is null then raise exception 'TAX_RULE_CHANGED'; end if;
      v_types := v_sent || array['bank'];
    end if;
  end if;
  v_all := v_types @> array['bank', 'cash', 'transfer'];
  if v_ontop then v_incl := false; end if;
  if not public.has_permission('pos','create') then raise exception 'FORBIDDEN'; end if;

  if v_client is not null then
    select id, invoice_no, total, paid_amount, change_amount, remaining into x from public.sales_invoices where client_ref = v_client;
    if found then
      return jsonb_build_object('id', x.id, 'invoice_no', x.invoice_no, 'total', x.total, 'paid', x.paid_amount,
                                'change', x.change_amount, 'remaining', x.remaining, 'duplicate', true);
    end if;
  end if;

  -- patch_26: اسم العميل ورقمه إلزاميان في كل بيع
  if v_customer is null and v_cphone is not null then
    select id into v_customer from public.customers where phone = v_cphone;
    if v_customer is null then
      if v_cname is null then raise exception 'CUSTOMER_REQUIRED'; end if;
      insert into public.customers (name, phone) values (v_cname, v_cphone)
      on conflict (phone) do update set phone = excluded.phone
      returning id into v_customer;
    end if;
  end if;
  if v_customer is not null then
    select phone into v_curphone from public.customers where id = v_customer;
    if not found then raise exception 'CUSTOMER_NOT_FOUND'; end if;
    if v_curphone is null and v_cphone is not null then
      update public.customers set phone = v_cphone where id = v_customer
        and not exists (select 1 from public.customers c2 where c2.phone = v_cphone);
      select phone into v_curphone from public.customers where id = v_customer;
    end if;
  end if;

  select * into v_shift from public.shifts where user_id = v_uid and status = 'open';
  if not found then raise exception 'NO_OPEN_SHIFT'; end if;
  select * into v_prof from public.profiles where id = v_uid;
  if jsonb_array_length(coalesce(p -> 'items', '[]'::jsonb)) = 0 then raise exception 'EMPTY_CART'; end if;
  if v_header_disc < 0 then raise exception 'INVALID_DISCOUNT'; end if;
  if v_offline is not null and (v_offline > now() + interval '5 minutes' or v_offline < now() - interval '7 days') then
    v_offline := null;
  end if;

  insert into public.sales_invoices (branch_id, shift_id, customer_id, sold_by, client_ref, offline_created_at, invoice_date, sales_order_id, prices_include_tax, tax_scope, note)
  values (v_shift.branch_id, v_shift.id, v_customer, v_prof.employee_id, v_client, v_offline, coalesce(v_offline, now()), v_order, v_incl, case when v_card then 'payment' end, left(nullif(btrim(p ->> 'note'), ''), 500))
  returning id, invoice_no into v_inv, v_inv_no;

  for it in select * from jsonb_array_elements(p -> 'items') loop
    select * into v_prod from public.products where id = (it ->> 'product_id')::uuid and is_active;
    if not found then raise exception 'PRODUCT_NOT_FOUND: %', it ->> 'product_id'; end if;

    v_qty   := (it ->> 'qty')::numeric;
    if v_qty is null or v_qty <= 0 then raise exception 'INVALID_QTY'; end if;
    v_price := coalesce((it ->> 'unit_price')::numeric, v_prod.retail_price);
    v_official := coalesce((select s.sell_price from public.v_current_sell_price s
                             where s.branch_id = v_shift.branch_id and s.product_id = v_prod.id),
                           v_prod.retail_price, 0);
    v_offgross := v_offgross + v_qty * greatest(v_official, 0);
    v_disc  := coalesce((it ->> 'discount')::numeric, 0);
    v_rate  := coalesce((select rate from public.tax_rates where id = v_prod.tax_rate_id and is_active), 0);
    v_net   := v_qty * v_price - v_disc;
    if v_net < 0 or v_disc < 0 then raise exception 'INVALID_DISCOUNT'; end if;
    v_tax   := case when v_incl then round(v_net * v_rate / (100 + v_rate), 3) else round(v_net * v_rate / 100, 3) end;

    select * into v_bal from public.stock_balances
     where branch_id = v_shift.branch_id and product_id = v_prod.id for update;
    if not found or (v_bal.qty_on_hand - v_bal.qty_reserved) < v_qty then
      raise exception 'INSUFFICIENT_STOCK: %', v_prod.name;
    end if;

    v_lotcost := public.internal_lot_cost(v_shift.branch_id, v_prod.id, v_qty, v_bal.avg_cost);
    insert into public.sales_invoice_items (invoice_id, product_id, qty, unit_price, unit_cost, discount, tax_rate, line_total, tax_amount)
    values (v_inv, v_prod.id, v_qty, v_price, v_lotcost, v_disc, v_rate, case when v_incl then v_net else v_net + v_tax end, v_tax);

    insert into public.stock_movements (branch_id, product_id, movement_type, qty_out, unit_cost, ref_type, ref_id)
    values (v_shift.branch_id, v_prod.id, 'sale', v_qty, v_lotcost, 'sales_invoices', v_inv);

    v_gross := v_gross + v_qty * v_price;
    v_linedisc := v_linedisc + v_disc;
    v_discount := v_discount + v_disc;
    v_taxtotal := v_taxtotal + v_tax;
    v_ratesum := v_ratesum + v_net * v_rate;
    v_netsum := v_netsum + v_net;
  end loop;

  v_discount := v_discount + v_header_disc;
  -- سقف الخصم: يُقاس التخفيض الفعلي مقابل سعر البيع الرسمي
  v_posdisc := coalesce((select s.value from public.settings s
                          where s.key = 'pos.discount_percent' and s.branch_id is null), '{}'::jsonb);
  v_posmode := coalesce(v_posdisc ->> 'mode', 'cap');
  if v_posmode = 'off' then
    v_maxpct := 0;
  elsif public.is_discount_manager() then
    v_maxpct := null;
  elsif v_posmode = 'all' then
    v_maxpct := greatest(coalesce((v_posdisc ->> 'global_percent')::numeric, 0), 0);
  elsif coalesce((v_posdisc ->> 'enabled')::boolean, false) then
    v_maxpct := greatest(coalesce((v_posdisc ->> 'percent')::numeric, 0), 0);
  else
    v_maxpct := 0;
  end if;
  if v_maxpct is not null and v_offgross > 0 then
    v_floor := v_offgross * (1 - v_maxpct / 100) - 0.005;
    if (v_gross - v_discount) < v_floor then raise exception 'DISCOUNT_LIMIT_EXCEEDED'; end if;
  end if;
  -- خصم الفاتورة العام يُقلّص وعاء الضريبة أيضاً
  if v_card then
    if v_gross - v_discount < 0 then raise exception 'INVALID_TOTAL'; end if;
    -- المبلغ الخاضع شامل ضريبته: تُستخرج منه بالنسبة نفسها، فإذا دُفعت الفاتورة كلها به كانت النسبة على كامل الصافي
    select coalesce(sum(round((e ->> 'amount')::numeric, 3)), 0) into v_cardpaid
      from jsonb_array_elements(coalesce(p -> 'payments', '[]'::jsonb)) e
      join public.payment_methods m on m.id = (e ->> 'payment_method_id')::uuid
     where m.type::text = any (v_types);
    v_eff := case when v_netsum > 0 then v_ratesum / v_netsum else 0 end;
    v_taxtotal := case
      when v_all and v_ontop then round((v_gross - v_discount) * v_eff / 100, 3)
      when v_all then round((v_gross - v_discount) * v_eff / (100 + v_eff), 3)
      else round(v_cardpaid * v_eff / (100 + v_eff), 3) end;
    -- البيع الآجل: المتبقي بلا ضريبة الآن، وتُضاف ضريبته عند التحصيل (patch_55). يُعلن التطبيق دعمه لذلك في tax_types
    if v_ontop and not v_all and v_eff > 0 and coalesce(p -> 'tax_types' ? 'credit', false) and public.internal_pos_credit_tax()
       and v_gross - v_discount + v_taxtotal
           - (select coalesce(sum(round((e ->> 'amount')::numeric, 3)), 0) from jsonb_array_elements(coalesce(p -> 'payments', '[]'::jsonb)) e) > 0.0005
       and not exists (select 1 from public.customers where id = v_customer and currency_code is not null and currency_code <> v_base) then
      v_credrate := round(v_eff, 6);
    end if;
    update public.sales_invoice_items s
       set tax_rate = case when v_taxtotal > 0 or v_credrate > 0 then s.tax_rate else 0 end,
           tax_amount = t.tax,
           line_total = round(s.qty * s.unit_price - s.discount, 3) + case when v_ontop then t.tax else 0 end
      from (select q.id, q.tax + case when q.rn = 1 then v_taxtotal - sum(q.tax) over () else 0 end as tax
              from (select i.id, round(case when v_ratesum > 0
                                  then v_taxtotal * (i.qty * i.unit_price - i.discount) * i.tax_rate / v_ratesum else 0 end, 3) as tax,
                           row_number() over (order by (i.qty * i.unit_price - i.discount) * i.tax_rate desc, i.id) as rn
                      from public.sales_invoice_items i where i.invoice_id = v_inv) q) t
     where s.id = t.id;
  elsif v_header_disc > 0 and v_gross - v_linedisc > 0 then
    v_factor := (v_gross - v_discount) / (v_gross - v_linedisc);
    if v_factor < 0 then v_factor := 0; end if;
    v_taxtotal := round(v_taxtotal * v_factor, 3);
    update public.sales_invoice_items
       set tax_amount = round(tax_amount * v_factor, 3),
           line_total = case when v_incl then line_total
                             else round(qty * unit_price - discount, 3) + round(tax_amount * v_factor, 3) end
     where invoice_id = v_inv;
  end if;
  v_total := case when v_incl then v_gross - v_discount else v_gross - v_discount + v_taxtotal end;
  if v_total < 0 then raise exception 'INVALID_TOTAL'; end if;
  v_subtotal := case when v_incl then v_gross - v_taxtotal else v_gross end;

  for pay in select * from jsonb_array_elements(coalesce(p -> 'payments', '[]'::jsonb)) loop
    v_amt  := round((pay ->> 'amount')::numeric, 3);
    v_recv := coalesce((pay ->> 'received_amount')::numeric, v_amt);
    if v_amt is null or v_amt <= 0 then raise exception 'INVALID_PAYMENT'; end if;
    select nullif(currency_code, v_base), type::text into v_mcur, v_ptype from public.payment_methods where id = (pay ->> 'payment_method_id')::uuid;
    if v_ptype in ('transfer', 'bank') then v_needs_customer := true; end if;
    v_pcur := nullif(nullif(pay ->> 'currency_code', ''), v_base);
    if v_mcur is distinct from v_pcur and v_pcur is not null then raise exception 'CURRENCY_MISMATCH'; end if;
    v_pcur := coalesce(v_pcur, v_mcur);
    v_prate := case when v_pcur is not null then coalesce(nullif(pay ->> 'exchange_rate', '')::numeric, public.fn_rate(v_pcur, current_date)) end;
    v_pfc := case when v_pcur is not null then coalesce(nullif(pay ->> 'amount_fc', '')::numeric, round(v_amt / v_prate, 3)) end;
    insert into public.sales_payments (invoice_id, payment_method_id, amount, received_amount, currency_code, amount_fc, exchange_rate)
    values (v_inv, (pay ->> 'payment_method_id')::uuid, v_amt, v_recv, v_pcur, v_pfc, v_prate);
    insert into public.cash_transactions (branch_id, shift_id, payment_method_id, tx_type, direction, amount, ref_type, ref_id)
    values (v_shift.branch_id, v_shift.id, (pay ->> 'payment_method_id')::uuid, 'sale', 'in', v_amt, 'sales_invoices', v_inv);
    v_paid := v_paid + v_amt;
    v_received := v_received + v_recv;
  end loop;

  if v_paid > v_total + 0.0005 then raise exception 'OVERPAID'; end if;
  v_remaining := greatest(v_total - v_paid, 0);
  if v_remaining > 0 and v_customer is null then raise exception 'CUSTOMER_REQUIRED_FOR_CREDIT'; end if;
  if (v_needs_customer or v_remaining > 0) and not (v_offline is not null and v_offline < timestamptz '2026-12-01 00:00+03') then
    if v_customer is null then raise exception 'CUSTOMER_REQUIRED'; end if;
    if v_curphone is null then raise exception 'CUSTOMER_PHONE_REQUIRED'; end if;
  end if;
  v_change := greatest(v_received - v_paid, 0);

  update public.sales_invoices
     set subtotal = v_subtotal, discount = v_discount, tax_amount = v_taxtotal, total = v_total,
         paid_amount = v_paid, change_amount = v_change, remaining = v_remaining, credit_tax_rate = v_credrate
   where id = v_inv;

  if v_order is not null then
    update public.sales_orders set status = 'converted', converted_invoice_id = v_inv
     where id = v_order and status in ('draft','sent','accepted');
  end if;

  return jsonb_build_object('id', v_inv, 'invoice_no', v_inv_no, 'total', v_total,
                            'paid', v_paid, 'change', v_change, 'remaining', v_remaining);
end $function$;

revoke all on function public.internal_pos_credit_tax() from public, anon, authenticated;
revoke all on function public.internal_collect_plan(uuid, uuid, numeric) from public, anon, authenticated;
revoke all on function public.trg_customer_payment_tax() from public, anon, authenticated;

-- 4) الجرد لفترة ────────────────────────────────────────────────────────────
alter table public.stock_counts add column if not exists period_from date;
alter table public.stock_counts add column if not exists period_to date;

drop function if exists public.fn_start_stock_count(uuid, text);
create or replace function public.fn_start_stock_count(p_branch uuid, p_note text default null, p_from date default null, p_to date default null)
returns uuid language plpgsql security definer set search_path = public as $$
declare v_id uuid;
begin
  if not public.has_permission('stock_counts','create') then raise exception 'FORBIDDEN'; end if;
  if not public.can_access_branch(p_branch) then raise exception 'FORBIDDEN_BRANCH'; end if;
  if (p_from is null) <> (p_to is null) or p_to < p_from then raise exception 'INVALID_PERIOD'; end if;
  insert into public.stock_counts (branch_id, status, started_at, note, period_from, period_to)
  values (p_branch, 'in_progress', now(), p_note, p_from, p_to) returning id into v_id;
  insert into public.stock_count_items (count_id, product_id, system_qty)
  select v_id, product_id, qty_on_hand from public.stock_balances where branch_id = p_branch;
  return v_id;
end $$;

create or replace function public.fn_set_count_period(p_count uuid, p_from date, p_to date)
returns void language plpgsql security definer set search_path = public as $$
declare c public.stock_counts%rowtype;
begin
  if not public.has_permission('stock_counts','update') then raise exception 'FORBIDDEN'; end if;
  if p_from is null or p_to is null or p_to < p_from then raise exception 'INVALID_PERIOD'; end if;
  select * into c from public.stock_counts where id = p_count for update;
  if not found then raise exception 'COUNT_NOT_FOUND'; end if;
  if not public.can_access_branch(c.branch_id) then raise exception 'FORBIDDEN_BRANCH'; end if;
  if c.status <> 'in_progress' then raise exception 'INVALID_STATUS: %', c.status; end if;
  update public.stock_counts set period_from = p_from, period_to = p_to where id = p_count;
end $$;

-- حركة كل منتج في موقع الجرد خلال الفترة (بتاريخ تسجيل الحركة، توقيت عُمان). للعرض فقط: التسوية تبقى على الرصيد الحالي
create or replace function public.fn_count_period(p_count uuid, p_from date, p_to date)
returns jsonb language plpgsql stable security definer set search_path = public as $$
declare v_branch uuid; v_out jsonb;
        v_a timestamptz := p_from::timestamp at time zone 'Asia/Muscat';
        v_b timestamptz := (p_to + 1)::timestamp at time zone 'Asia/Muscat';
begin
  if not public.has_permission('stock_counts','view') then raise exception 'FORBIDDEN'; end if;
  if p_from is null or p_to is null or p_to < p_from then raise exception 'INVALID_PERIOD'; end if;
  select branch_id into v_branch from public.stock_counts where id = p_count;
  if not found then raise exception 'COUNT_NOT_FOUND'; end if;
  if not public.can_access_branch(v_branch) then raise exception 'FORBIDDEN_BRANCH'; end if;

  with mv as (
    select m.product_id, m.qty_in, m.qty_out, m.created_at >= v_a as inside,
           (m.movement_type = 'damage' and d.loss_type = 'damaged') as is_dmg
      from public.stock_movements m
      left join public.damaged_items d on m.ref_type = 'damaged_items' and d.id = m.ref_id
     where m.branch_id = v_branch and m.created_at < v_b
  ), g as (
    select product_id, sum(qty_in - qty_out) filter (where not inside) as opening,
           sum(qty_in) filter (where inside) as qin,
           sum(qty_out) filter (where inside and is_dmg is not true) as qout,
           sum(qty_out) filter (where inside and is_dmg) as dmg,
           sum(qty_in - qty_out) as closing
      from mv group by 1
  ), rd as (  -- أرجعه العميل تالفاً: لم يعد إلى رصيد المخزن
    select product_id, sum(qty) as q from public.damaged_items
     where branch_id = v_branch and source_type <> 'manual' and loss_type = 'damaged' and damaged_at between p_from and p_to
     group by 1
  )
  select coalesce(jsonb_object_agg(coalesce(g.product_id, rd.product_id), jsonb_build_object(
           'opening', coalesce(g.opening, 0), 'in', coalesce(g.qin, 0), 'out', coalesce(g.qout, 0),
           'damaged', coalesce(g.dmg, 0) + coalesce(rd.q, 0), 'closing', coalesce(g.closing, 0))), '{}'::jsonb)
    into v_out from g full join rd on rd.product_id = g.product_id;
  return v_out;
end $$;
revoke all on function public.fn_start_stock_count(uuid, text, date, date) from public, anon;
revoke all on function public.fn_set_count_period(uuid, date, date) from public, anon;
revoke all on function public.fn_count_period(uuid, date, date) from public, anon;
grant execute on function public.fn_start_stock_count(uuid, text, date, date) to authenticated, service_role;
grant execute on function public.fn_set_count_period(uuid, date, date) to authenticated, service_role;
grant execute on function public.fn_count_period(uuid, date, date) to authenticated, service_role;

notify pgrst, 'reload schema';
