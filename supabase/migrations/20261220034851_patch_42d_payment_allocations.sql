-- Patch 42/د — تخصيص السندات والشيكات على الفواتير
--   كان السند غير المخصص لا يُنقص المتبقي على أي فاتورة، فيظهر العميل/المورد مديناً بمبلغ دفعه فعلاً
create table if not exists public.payment_allocations (
  id uuid primary key default gen_random_uuid(),
  source_table text not null,
  source_id uuid not null,
  doc_table text not null,
  doc_id uuid not null,
  amount numeric(18,3) not null check (amount > 0),
  is_auto boolean not null default true,
  created_at timestamptz not null default now()
);
create index if not exists payment_allocations_source_idx on public.payment_allocations (source_table, source_id);
create index if not exists payment_allocations_doc_idx on public.payment_allocations (doc_table, doc_id);
alter table public.payment_allocations enable row level security;
drop policy if exists sel on public.payment_allocations;
create policy sel on public.payment_allocations for select to authenticated
  using ((select public.has_permission('customers','view')) or (select public.has_permission('suppliers','view'))
         or (select public.has_permission('accounting','view')));

-- توزيع مبلغ على فواتير العميل من الأقدم للأحدث
create or replace function public.internal_allocate_customer(p_customer uuid, p_amount numeric,
                                                             p_src_table text, p_src_id uuid)
returns numeric language plpgsql security definer set search_path = public as $function$
declare r record; v_left numeric := round(coalesce(p_amount, 0), 3); v_take numeric;
begin
  if p_customer is null or v_left <= 0 then return 0; end if;
  for r in select id, remaining from public.sales_invoices
            where customer_id = p_customer and status <> 'cancelled' and coalesce(remaining, 0) > 0
            order by invoice_date, invoice_no
            for update
  loop
    exit when v_left <= 0.0005;
    v_take := round(least(v_left, r.remaining), 3);
    if v_take <= 0 then continue; end if;
    update public.sales_invoices
       set paid_amount = coalesce(paid_amount, 0) + v_take,
           remaining = greatest(coalesce(remaining, 0) - v_take, 0)
     where id = r.id;
    insert into public.payment_allocations (source_table, source_id, doc_table, doc_id, amount)
    values (p_src_table, p_src_id, 'sales_invoices', r.id, v_take);
    v_left := v_left - v_take;
  end loop;
  return round(coalesce(p_amount, 0) - v_left, 3);
end $function$;

-- توزيع مبلغ على فواتير المورد من الأقدم للأحدث (بالعملة الأساسية فقط)
create or replace function public.internal_allocate_supplier(p_supplier uuid, p_amount numeric,
                                                             p_src_table text, p_src_id uuid)
returns numeric language plpgsql security definer set search_path = public as $function$
declare r record; v_left numeric := round(coalesce(p_amount, 0), 3); v_take numeric;
        v_base text := public.internal_base_currency();
begin
  if p_supplier is null or v_left <= 0 then return 0; end if;
  for r in select id, remaining, paid_amount from public.purchase_invoices
            where supplier_id = p_supplier and status = 'posted' and coalesce(remaining, 0) > 0
              and coalesce(currency_code, v_base) = v_base
            order by invoice_date, invoice_no
            for update
  loop
    exit when v_left <= 0.0005;
    v_take := round(least(v_left, r.remaining), 3);
    if v_take <= 0 then continue; end if;
    update public.purchase_invoices
       set paid_amount = coalesce(paid_amount, 0) + v_take,
           remaining = greatest(coalesce(remaining, 0) - v_take, 0),
           payment_status = (case when coalesce(remaining, 0) - v_take <= 0.0005 then 'paid' else 'partial' end)::public.pay_status
     where id = r.id;
    insert into public.payment_allocations (source_table, source_id, doc_table, doc_id, amount)
    values (p_src_table, p_src_id, 'purchase_invoices', r.id, v_take);
    v_left := v_left - v_take;
  end loop;
  return round(coalesce(p_amount, 0) - v_left, 3);
end $function$;

-- سند قبض من عميل: إن لم تُحدَّد فاتورة، يوزَّع تلقائياً من الأقدم
create or replace function public.trg_customer_payment_apply()
returns trigger language plpgsql security definer set search_path = public as $function$
declare v_inv public.sales_invoices%rowtype;
begin
  if new.invoice_id is not null then
    select * into v_inv from public.sales_invoices where id = new.invoice_id for update;
    if not found or v_inv.status = 'cancelled' then raise exception 'INVALID_INVOICE'; end if;
    if new.amount > v_inv.remaining then raise exception 'PAYMENT_EXCEEDS_REMAINING'; end if;
    update public.sales_invoices
       set paid_amount = paid_amount + new.amount,
           remaining = remaining - new.amount
     where id = new.invoice_id;
    insert into public.payment_allocations (source_table, source_id, doc_table, doc_id, amount, is_auto)
    values ('customer_payments', new.id, 'sales_invoices', new.invoice_id, new.amount, false);
  else
    perform public.internal_allocate_customer(new.customer_id, new.amount, 'customer_payments', new.id);
  end if;
  insert into public.cash_transactions (branch_id, shift_id, payment_method_id, tx_type, direction, amount, ref_type, ref_id)
  values (new.branch_id, new.shift_id, new.payment_method_id, 'collection', 'in', new.amount, 'customer_payments', new.id);
  return new;
end $function$;

-- سند صرف لمورد: إن لم تُحدَّد فاتورة ولا مطالبة، يوزَّع تلقائياً من الأقدم
create or replace function public.trg_supplier_payment_autoalloc()
returns trigger language plpgsql security definer set search_path = public as $function$
begin
  if new.invoice_id is null and new.bill_id is null then
    perform public.internal_allocate_supplier(new.supplier_id, new.amount, 'supplier_payments', new.id);
  elsif new.invoice_id is not null then
    insert into public.payment_allocations (source_table, source_id, doc_table, doc_id, amount, is_auto)
    values ('supplier_payments', new.id, 'purchase_invoices', new.invoice_id, new.amount, false);
  else
    insert into public.payment_allocations (source_table, source_id, doc_table, doc_id, amount, is_auto)
    values ('supplier_payments', new.id, 'supplier_bills', new.bill_id, new.amount, false);
  end if;
  return new;
end $function$;

drop trigger if exists auto_allocate on public.supplier_payments;
create trigger auto_allocate after insert on public.supplier_payments
for each row execute function public.trg_supplier_payment_autoalloc();
