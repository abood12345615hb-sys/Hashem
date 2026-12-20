-- Patch 42/أ — الاستبدال: نصيب الصنف المرتجع من صافي الفاتورة + سقف + تقريب 3 خانات
create or replace function public.fn_post_exchange(p jsonb)
returns jsonb language plpgsql security definer set search_path = public as $function$
declare
  v_inv public.sales_invoices%rowtype; v_shift public.shifts%rowtype;
  v_ex uuid; v_ex_no text; it jsonb; ii public.sales_invoice_items%rowtype;
  v_prod public.products%rowtype; v_bal public.stock_balances%rowtype;
  v_qty numeric; v_price numeric; v_rate numeric; v_line numeric; v_tax numeric; v_cond item_condition;
  v_ret_total numeric := 0; v_new_total numeric := 0; v_diff numeric;
  v_method uuid := nullif(p ->> 'settlement_method_id', '')::uuid;
  v_incl boolean := public.internal_prices_include_tax();
  v_lines numeric; v_factor numeric; v_prev_ret numeric; v_prev_ex numeric; v_cap numeric;
begin
  if not public.has_permission('exchanges','create') then raise exception 'FORBIDDEN'; end if;
  select * into v_inv from public.sales_invoices where id = (p ->> 'invoice_id')::uuid for update;
  if not found or v_inv.status = 'cancelled' then raise exception 'INVALID_INVOICE'; end if;
  if not public.can_access_branch(v_inv.branch_id) then raise exception 'FORBIDDEN_BRANCH'; end if;
  select * into v_shift from public.shifts where user_id = auth.uid() and status = 'open';
  if not found then raise exception 'NO_OPEN_SHIFT'; end if;
  if jsonb_array_length(coalesce(p -> 'returned', '[]'::jsonb)) = 0
     or jsonb_array_length(coalesce(p -> 'given', '[]'::jsonb)) = 0 then
    raise exception 'EXCHANGE_NEEDS_BOTH_SIDES';
  end if;

  select coalesce(sum(line_total), 0) into v_lines from public.sales_invoice_items where invoice_id = v_inv.id;
  v_factor := case when v_lines > 0 then greatest(v_inv.total, 0) / v_lines else 0 end;

  insert into public.exchanges (original_invoice_id, branch_id, customer_id, shift_id, settlement_method_id, status)
  values (v_inv.id, v_inv.branch_id, v_inv.customer_id, v_shift.id, v_method, 'posted')
  returning id, exchange_no into v_ex, v_ex_no;

  for it in select * from jsonb_array_elements(p -> 'returned') loop
    select * into ii from public.sales_invoice_items
     where id = (it ->> 'invoice_item_id')::uuid and invoice_id = v_inv.id;
    if not found then raise exception 'ITEM_NOT_IN_INVOICE'; end if;
    v_qty := (it ->> 'qty')::numeric;
    if v_qty is null or v_qty <= 0 then raise exception 'INVALID_QTY'; end if;
    v_cond := coalesce(nullif(it ->> 'condition', ''), 'resalable')::item_condition;
    v_line := round(ii.line_total / ii.qty * v_qty * v_factor, 3);

    insert into public.exchange_items (exchange_id, direction, product_id, qty, unit_price, condition, invoice_item_id)
    values (v_ex, 'returned', ii.product_id, v_qty, round(ii.line_total / ii.qty * v_factor, 3), v_cond, ii.id);

    if v_cond = 'resalable' then
      insert into public.stock_movements (branch_id, product_id, movement_type, qty_in, unit_cost, ref_type, ref_id)
      values (v_inv.branch_id, ii.product_id, 'exchange_in', v_qty, ii.unit_cost, 'exchanges', v_ex);
    else
      insert into public.damaged_items (branch_id, product_id, qty, unit_cost, reason, source_type, source_id)
      values (v_inv.branch_id, ii.product_id, v_qty, ii.unit_cost, 'استبدال - تالف', 'sales_return', v_ex);
    end if;
    v_ret_total := v_ret_total + v_line;
  end loop;

  for it in select * from jsonb_array_elements(p -> 'given') loop
    select * into v_prod from public.products where id = (it ->> 'product_id')::uuid and is_active;
    if not found then raise exception 'PRODUCT_NOT_FOUND'; end if;
    v_qty := (it ->> 'qty')::numeric;
    if v_qty is null or v_qty <= 0 then raise exception 'INVALID_QTY'; end if;
    v_price := coalesce((it ->> 'unit_price')::numeric, v_prod.retail_price);
    v_rate := coalesce((select rate from public.tax_rates where id = v_prod.tax_rate_id and is_active), 0);

    select * into v_bal from public.stock_balances
     where branch_id = v_inv.branch_id and product_id = v_prod.id for update;
    if not found or (v_bal.qty_on_hand - v_bal.qty_reserved) < v_qty then
      raise exception 'INSUFFICIENT_STOCK: %', v_prod.name;
    end if;

    v_tax := case when v_incl then round(v_qty * v_price * v_rate / (100 + v_rate), 3) else round(v_qty * v_price * v_rate / 100, 3) end;
    insert into public.exchange_items (exchange_id, direction, product_id, qty, unit_price, condition, tax_amount)
    values (v_ex, 'given', v_prod.id, v_qty, v_price, 'resalable', v_tax);
    insert into public.stock_movements (branch_id, product_id, movement_type, qty_out, unit_cost, ref_type, ref_id)
    values (v_inv.branch_id, v_prod.id, 'exchange_out', v_qty, v_bal.avg_cost, 'exchanges', v_ex);

    v_new_total := v_new_total + v_qty * v_price + case when v_incl then 0 else v_tax end;
  end loop;

  v_ret_total := round(v_ret_total, 3); v_new_total := round(v_new_total, 3);

  select coalesce(sum(refund_amount), 0) into v_prev_ret
    from public.sales_returns where invoice_id = v_inv.id and status = 'posted';
  select coalesce(sum(returned_total), 0) into v_prev_ex
    from public.exchanges where original_invoice_id = v_inv.id and status = 'posted' and id <> v_ex;
  v_cap := greatest(greatest(v_inv.total, 0) - v_prev_ret - v_prev_ex, 0);
  if v_ret_total > v_cap and v_ret_total > 0 then
    update public.exchange_items set unit_price = round(unit_price * v_cap / v_ret_total, 3)
     where exchange_id = v_ex and direction = 'returned';
    v_ret_total := round(v_cap, 3);
  end if;

  v_diff := v_new_total - v_ret_total;
  update public.exchanges set returned_total = v_ret_total, new_total = v_new_total, difference = v_diff where id = v_ex;

  if v_diff > 0 then
    insert into public.cash_transactions (branch_id, shift_id, payment_method_id, tx_type, direction, amount, ref_type, ref_id)
    values (v_inv.branch_id, v_shift.id, v_method, 'sale', 'in', v_diff, 'exchanges', v_ex);
  elsif v_diff < 0 then
    insert into public.cash_transactions (branch_id, shift_id, payment_method_id, tx_type, direction, amount, ref_type, ref_id)
    values (v_inv.branch_id, v_shift.id, v_method, 'refund', 'out', abs(v_diff), 'exchanges', v_ex);
  end if;

  update public.sales_invoices set status = 'partially_returned' where id = v_inv.id and status = 'completed';

  return jsonb_build_object('id', v_ex, 'exchange_no', v_ex_no, 'returned_total', v_ret_total,
                            'new_total', v_new_total, 'difference', v_diff);
end $function$;

create or replace function public.internal_post_exchange(p_ex uuid)
returns void language plpgsql security definer set search_path = public as $function$
declare
  x public.exchanges%rowtype; v_rg numeric; v_rt numeric; v_ret_cost numeric; v_ret_tax numeric; v_ret_net numeric;
  v_given_net numeric; v_given_tax numeric; v_given_cost numeric; v_diff numeric; v_lines jsonb; v_gt numeric;
begin
  select * into x from public.exchanges where id = p_ex;
  if not found or x.status <> 'posted' then return; end if;

  select coalesce(sum(ei.qty * sii.line_total / sii.qty), 0),
         coalesce(sum(ei.qty * coalesce(sii.tax_amount, sii.line_total - (sii.qty * sii.unit_price - sii.discount)) / sii.qty), 0),
         coalesce(sum(case when ei.condition = 'resalable' then ei.qty * sii.unit_cost else 0 end), 0)
    into v_rg, v_rt, v_ret_cost
    from public.exchange_items ei join public.sales_invoice_items sii on sii.id = ei.invoice_item_id
   where ei.exchange_id = p_ex and ei.direction = 'returned';
  v_ret_tax := case when v_rg > 0 then round(x.returned_total * v_rt / v_rg, 3) else 0 end;
  v_ret_net := x.returned_total - v_ret_tax;
  v_ret_cost := round(v_ret_cost, 3);

  select coalesce(sum(qty * unit_price), 0), sum(tax_amount) into v_given_net, v_gt
    from public.exchange_items where exchange_id = p_ex and direction = 'given';
  if v_gt is not null then
    v_given_tax := round(v_gt, 3);
    v_given_net := x.new_total - v_given_tax;
  else
    v_given_net := round(v_given_net, 3);
    v_given_tax := x.new_total - v_given_net;
  end if;

  select round(coalesce(sum(qty_out * unit_cost), 0), 3) into v_given_cost
    from public.stock_movements where ref_type = 'exchanges' and ref_id = p_ex and movement_type = 'exchange_out';

  v_diff := x.new_total - x.returned_total;
  v_lines := jsonb_build_array(
    public.internal_line(public.internal_acc('sales_returns'), v_ret_net, 0, x.branch_id),
    public.internal_line(public.internal_acc('vat_output'), v_ret_tax, 0, x.branch_id),
    public.internal_line(public.internal_acc('sales_revenue'), 0, v_given_net, x.branch_id),
    public.internal_line(public.internal_acc('vat_output'), 0, v_given_tax, x.branch_id),
    public.internal_line(public.internal_method_acc(x.settlement_method_id), greatest(v_diff, 0), greatest(-v_diff, 0), x.branch_id, 'تسوية فرق الاستبدال'),
    public.internal_line(public.internal_acc('inventory'), v_ret_cost, 0, x.branch_id),
    public.internal_line(public.internal_acc('cogs'), 0, v_ret_cost, x.branch_id),
    public.internal_line(public.internal_acc('cogs'), v_given_cost, 0, x.branch_id),
    public.internal_line(public.internal_acc('inventory'), 0, v_given_cost, x.branch_id));

  perform public.internal_post_je('exchanges', p_ex::text, 'exchange', x.created_at::date, x.branch_id,
                                  'استبدال ' || x.exchange_no, v_lines);
end $function$;
