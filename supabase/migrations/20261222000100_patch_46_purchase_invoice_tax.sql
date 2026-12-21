-- patch 46: خانة الضريبة على إجمالي فاتورة الشراء (نسبة أو مبلغ) بدل ضريبة كل بند.
-- الضريبة تُحسب على (المجموع − الخصومات + التكاليف الإضافية) وتُخزَّن في purchase_invoices.tax_rate / tax_amount،
-- وتُرحَّل إلى حساب ضريبة المدخلات، ولا تدخل في تكلفة المخزون. الطلبات القديمة (ضريبة لكل بند) تبقى تعمل كما هي.
alter table public.purchase_invoices add column if not exists tax_rate numeric;
comment on column public.purchase_invoices.tax_rate is 'نسبة الضريبة على إجمالي الفاتورة؛ null = الضريبة محسوبة لكل بند (الأسلوب القديم)';

CREATE OR REPLACE FUNCTION public.fn_post_purchase(p jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v__sod jsonb;
  v_branch uuid := (p ->> 'branch_id')::uuid;
  v_supplier uuid := (p ->> 'supplier_id')::uuid;
  v_date date := coalesce(nullif(p ->> 'invoice_date', '')::date, current_date);
  v_base text := public.internal_base_currency();
  v_sup public.suppliers%rowtype; v_cur text; v_rate numeric;
  v_po uuid := nullif(p ->> 'purchase_order_id', '')::uuid; v_po_status text; v_po_supplier uuid;
  v_inv uuid; v_inv_no text; it jsonb; v_mv bigint; v_prod uuid; v_track boolean;
  v_hdisc numeric := coalesce((p ->> 'discount')::numeric, 0);
  v_extra numeric := coalesce((p ->> 'extra_costs')::numeric, 0);
  v_paid  numeric := coalesce((p ->> 'paid_amount')::numeric, 0);
  v_qty numeric; v_cost numeric; v_disc numeric; v_trate numeric; v_net numeric; v_tax numeric;
  v_sum_net numeric := 0; v_subtotal numeric := 0; v_ldisc numeric := 0; v_taxtotal numeric := 0;
  v_alloc numeric; v_landed numeric; v_total numeric;
  b_sub numeric; b_disc numeric; b_tax numeric; b_extra numeric; b_total numeric;
  v_batch text; v_exp date;
  v_header_tax boolean := nullif(p ->> 'tax_rate', '') is not null or nullif(p ->> 'tax_amount', '') is not null;
  v_hrate numeric; v_htax numeric; v_taxbase numeric;
begin
  if not public.has_permission('purchases','create') then raise exception 'FORBIDDEN'; end if;
  v__sod := public.internal_sod_gate('purchase', 'fn_post_purchase', p, v_branch);
  if v__sod is not null then return v__sod; end if;
  if not public.can_access_branch(v_branch) then raise exception 'FORBIDDEN_BRANCH'; end if;
  if jsonb_array_length(coalesce(p -> 'items', '[]'::jsonb)) = 0 then raise exception 'EMPTY_INVOICE'; end if;
  select * into v_sup from public.suppliers where id = v_supplier;
  if not found then raise exception 'PARTY_REQUIRED'; end if;

  v_cur := coalesce(nullif(p ->> 'currency_code', ''), v_sup.currency_code, v_base);
  if v_cur <> coalesce(v_sup.currency_code, v_base) then raise exception 'CURRENCY_MISMATCH'; end if;
  v_rate := case when v_cur = v_base then 1
                 else coalesce(nullif(p ->> 'exchange_rate', '')::numeric, public.fn_rate(v_cur, v_date)) end;
  if v_rate is null or v_rate <= 0 then raise exception 'INVALID_RATE'; end if;

  if v_po is not null then
    select status, supplier_id into v_po_status, v_po_supplier from public.purchase_orders where id = v_po for update;
    if not found then raise exception 'PO_NOT_FOUND'; end if;
    if v_po_supplier <> v_supplier then raise exception 'INVOICE_PARTY_MISMATCH'; end if;
    if v_po_status not in ('approved','partially_received') then raise exception 'PO_NOT_APPROVED'; end if;
  end if;

  for it in select * from jsonb_array_elements(p -> 'items') loop
    v_sum_net := v_sum_net + (it ->> 'qty')::numeric * (it ->> 'unit_cost')::numeric
                 - coalesce((it ->> 'discount')::numeric, 0);
  end loop;
  v_alloc := v_extra - v_hdisc;

  -- الضريبة على إجمالي الفاتورة: المبلغ المكتوب يُعتمد كما هو، وإلا يُحسب من النسبة
  if v_header_tax then
    v_taxbase := round(v_sum_net + v_alloc, 3);
    v_htax := round(coalesce(nullif(p ->> 'tax_amount', '')::numeric,
                             v_taxbase * nullif(p ->> 'tax_rate', '')::numeric / 100), 3);
    v_hrate := coalesce(nullif(p ->> 'tax_rate', '')::numeric,
                        case when v_taxbase > 0 then round(v_htax * 100 / v_taxbase, 4) else 0 end);
    if v_hrate < 0 or v_hrate > 100 or v_htax < 0 or v_htax > greatest(v_taxbase, 0) then raise exception 'INVALID_TAX'; end if;
  end if;

  insert into public.purchase_invoices (supplier_id, branch_id, invoice_date, note, status, currency_code, exchange_rate,
                                        due_date, purchase_order_id, tax_rate)
  values (v_supplier, v_branch, v_date, p ->> 'note', 'posted', nullif(v_cur, v_base), v_rate,
          coalesce(nullif(p ->> 'due_date', '')::date, v_date + coalesce(v_sup.payment_terms_days, 0)), v_po, v_hrate)
  returning id, invoice_no into v_inv, v_inv_no;

  for it in select * from jsonb_array_elements(p -> 'items') loop
    v_prod := (it ->> 'product_id')::uuid;
    v_qty  := (it ->> 'qty')::numeric;
    v_cost := (it ->> 'unit_cost')::numeric;
    v_disc := coalesce((it ->> 'discount')::numeric, 0);
    v_trate := coalesce((it ->> 'tax_rate')::numeric, 0);
    if v_qty is null or v_qty <= 0 or v_cost is null or v_cost < 0 then raise exception 'INVALID_ITEM'; end if;
    v_net := v_qty * v_cost - v_disc;
    if v_header_tax then  -- توزيع ضريبة الفاتورة على البنود بالتناسب (يحتاجها حساب المرتجع)
      v_trate := v_hrate;
      v_tax := case when v_sum_net > 0 then round(v_htax * v_net / v_sum_net, 3) else 0 end;
    else
      v_tax := round(v_net * v_trate / 100, 3);
    end if;
    v_landed := case when v_sum_net > 0 then (v_net + v_alloc * v_net / v_sum_net) / v_qty else v_cost end;
    v_landed := greatest(v_landed, 0) * v_rate;
    v_batch := nullif(trim(it ->> 'batch_no'), '');
    v_exp := nullif(it ->> 'expiry_date', '')::date;
    select track_expiry into v_track from public.products where id = v_prod;
    if coalesce(v_track, false) and v_exp is null then raise exception 'EXPIRY_REQUIRED'; end if;

    insert into public.purchase_invoice_items (invoice_id, product_id, qty, unit_cost, discount, tax_rate, line_total,
                                               unit_cost_fc, batch_no, expiry_date)
    values (v_inv, v_prod, v_qty, round(v_cost * v_rate, 4), round(v_disc * v_rate, 3), v_trate,
            round((v_net + v_tax) * v_rate, 3), case when v_cur <> v_base then v_cost end, v_batch, v_exp);

    insert into public.stock_movements (branch_id, product_id, movement_type, qty_in, unit_cost, lot_price, ref_type, ref_id)
    values (v_branch, v_prod, 'purchase', v_qty, v_landed, round(v_net / v_qty * v_rate, 3), 'purchase_invoices', v_inv)
    returning id into v_mv;

    if v_batch is not null or v_exp is not null then
      insert into public.product_batches (branch_id, product_id, batch_no, expiry_date, qty_received, qty_remaining,
                                          movement_id, source_type, source_id)
      values (v_branch, v_prod, v_batch, v_exp, v_qty, v_qty, v_mv, 'purchase_invoices', v_inv);
    end if;

    update public.products set cost_price = round(v_landed, 3) where id = v_prod;

    if v_po is not null then
      update public.purchase_order_items set received_qty = received_qty + v_qty where po_id = v_po and product_id = v_prod;
    end if;

    v_subtotal := v_subtotal + v_qty * v_cost;
    v_ldisc := v_ldisc + v_disc;
    v_taxtotal := v_taxtotal + v_tax;
  end loop;

  if v_header_tax then v_taxtotal := v_htax; end if;
  v_ldisc := v_ldisc + v_hdisc;
  v_total := v_subtotal - v_ldisc + v_taxtotal + v_extra;
  if v_total < 0 then raise exception 'INVALID_TOTAL'; end if;
  if v_paid < 0 or v_paid > v_total then raise exception 'INVALID_PAID_AMOUNT'; end if;

  b_sub := round(v_subtotal * v_rate, 3); b_disc := round(v_ldisc * v_rate, 3);
  b_tax := round(v_taxtotal * v_rate, 3); b_extra := round(v_extra * v_rate, 3);
  b_total := b_sub - b_disc + b_tax + b_extra;

  update public.purchase_invoices
     set subtotal = b_sub, discount = b_disc, tax_amount = b_tax, extra_costs = b_extra,
         total = b_total, paid_amount = 0, remaining = b_total, payment_status = 'unpaid',
         total_fc = case when v_cur <> v_base then round(v_total, 3) end, paid_fc = 0,
         remaining_fc = case when v_cur <> v_base then round(v_total, 3) end
   where id = v_inv;

  if v_po is not null then
    update public.purchase_orders po
       set status = case when exists (select 1 from public.purchase_order_items i where i.po_id = v_po and i.received_qty < i.qty)
                         then 'partially_received' else 'received' end
     where po.id = v_po;
  end if;

  if v_paid > 0 then
    insert into public.supplier_payments (supplier_id, invoice_id, amount, payment_method_id, paid_at, currency_code, amount_fc, exchange_rate)
    values (v_supplier, v_inv, case when v_cur <> v_base then round(v_paid * v_rate, 3) else v_paid end,
            nullif(p ->> 'payment_method_id', '')::uuid, v_date,
            nullif(v_cur, v_base), case when v_cur <> v_base then round(v_paid, 3) end, case when v_cur <> v_base then v_rate end);
  end if;

  return jsonb_build_object('id', v_inv, 'invoice_no', v_inv_no, 'total', b_total, 'total_fc', case when v_cur <> v_base then v_total end,
                            'paid', v_paid, 'remaining', v_total - v_paid);
end $function$;

CREATE OR REPLACE FUNCTION public.internal_post_purchase_return(p_ret uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_r public.purchase_returns%rowtype; v_tax numeric; v_inv public.purchase_invoices%rowtype; v_cur text;
begin
  select * into v_r from public.purchase_returns where id = p_ret;
  if not found or v_r.status <> 'posted' then return; end if;
  select * into v_inv from public.purchase_invoices where id = v_r.invoice_id;
  v_cur := nullif(v_inv.currency_code, public.internal_base_currency());
  select round(coalesce(sum(case when ii.line_total > 0
                           then pri.line_total * (ii.line_total - (ii.qty * ii.unit_cost - ii.discount)) / ii.line_total
                           else 0 end), 0), 3)
    into v_tax
    from public.purchase_return_items pri
    left join lateral (select x.* from public.purchase_invoice_items x
                        where x.invoice_id = v_r.invoice_id and x.product_id = pri.product_id limit 1) ii on true
   where pri.return_id = p_ret;
  -- ضريبة على إجمالي الفاتورة: يُعكس نصيب المرتجع من ضريبتها بالنسبة نفسها
  if v_inv.tax_rate is not null then
    v_tax := case when v_inv.total > 0 then round(v_r.total * v_inv.tax_amount / v_inv.total, 3) else 0 end;
  end if;
  perform public.internal_post_je('purchase_returns', p_ret::text, 'return', v_r.return_date, v_r.branch_id,
    'مرتجع مشتريات ' || v_r.return_no,
    jsonb_build_array(
      public.internal_line_fc(public.internal_acc('payables'), v_r.total, 0, v_r.branch_id, null, 'supplier', v_r.supplier_id,
                              v_cur, case when v_cur is not null then round(v_r.total / v_inv.exchange_rate, 3) end, v_inv.exchange_rate),
      public.internal_line(public.internal_acc('inventory'), 0, v_r.total - v_tax, v_r.branch_id),
      public.internal_line(public.internal_acc('vat_input'), 0, v_tax, v_r.branch_id)));
end $function$;
