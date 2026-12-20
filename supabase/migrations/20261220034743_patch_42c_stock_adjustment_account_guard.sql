-- Patch 42/ج — تقييد الحساب المقابل في تسوية المخزون
--   كان يقبل أي حساب: حساب المخزون نفسه (فلا يتغير شيء في الدفاتر) أو العملاء/الموردين (بلا طرف)
create or replace function public.internal_adjustment_account_ok(p_acc uuid)
returns boolean language plpgsql stable security definer set search_path = public as $function$
declare k text; v uuid;
begin
  if p_acc is null then return false; end if;
  if exists (select 1 from public.accounts where id = p_acc and (is_group or not is_active)) then return false; end if;
  -- حسابات لا يجوز أن تكون الطرف المقابل لتسوية المخزون
  foreach k in array array['inventory','receivables','payables','cheques_receivable','cheques_payable',
                           'vat_input','vat_output','vat_payable','inventory_transit','cash_default'] loop
    begin
      select account_id into v from public.account_mappings where key = k;
      if v is not null and v = p_acc then return false; end if;
    exception when others then null;
    end;
  end loop;
  return true;
end $function$;

create or replace function public.fn_post_stock_adjustment(p jsonb)
returns jsonb language plpgsql security definer set search_path = public as $function$
declare
  v__sod jsonb;
  v_branch uuid := nullif(p ->> 'branch_id', '')::uuid; v_kind text := p ->> 'kind';
  v_date date := coalesce(nullif(p ->> 'adj_date', '')::date, current_date);
  v_acc uuid := nullif(p ->> 'account_id', '')::uuid;
  v_id uuid; v_no text; it jsonb; v_qty numeric; v_cost numeric; v_avg numeric; v_total numeric := 0; v_val numeric;
begin
  if not public.has_permission('stock_adjustments', 'create') then raise exception 'FORBIDDEN'; end if;
  v__sod := public.internal_sod_gate('stock_adjustment', 'fn_post_stock_adjustment', p, v_branch);
  if v__sod is not null then return v__sod; end if;
  if v_branch is null or not public.can_access_branch(v_branch) then raise exception 'FORBIDDEN_BRANCH'; end if;
  if v_kind not in ('opening','increase','decrease') then raise exception 'INVALID_KIND'; end if;
  if jsonb_array_length(coalesce(p -> 'items', '[]'::jsonb)) = 0 then raise exception 'NO_ITEMS'; end if;
  perform public.internal_assert_open(v_date);
  if v_kind <> 'opening' then
    v_acc := coalesce(v_acc, public.internal_acc('stock_adjustment'));
    if exists (select 1 from public.accounts where id = v_acc and is_group) then raise exception 'ACCOUNT_IS_GROUP'; end if;
    if not public.internal_adjustment_account_ok(v_acc) then raise exception 'INVALID_ADJUSTMENT_ACCOUNT'; end if;
  else
    v_acc := public.internal_acc('opening_equity');
  end if;

  v_no := public.internal_next_doc_no('adjust', v_branch);
  insert into public.stock_adjustments (adj_no, branch_id, adj_date, kind, reason, account_id)
  values (v_no, v_branch, v_date, v_kind, nullif(p ->> 'reason', ''), v_acc) returning id into v_id;

  for it in select * from jsonb_array_elements(p -> 'items') loop
    v_qty := coalesce((it ->> 'qty')::numeric, 0);
    if v_qty <= 0 then raise exception 'INVALID_QTY'; end if;
    if not exists (select 1 from public.products where id = (it ->> 'product_id')::uuid) then raise exception 'PRODUCT_NOT_FOUND'; end if;
    select avg_cost into v_avg from public.stock_balances where branch_id = v_branch and product_id = (it ->> 'product_id')::uuid;
    if v_kind = 'decrease' then
      v_cost := public.internal_lot_cost(v_branch, (it ->> 'product_id')::uuid, v_qty, coalesce(v_avg, 0));
    else
      v_cost := coalesce(nullif(it ->> 'unit_cost', '')::numeric, v_avg,
                         (select cost_price from public.products where id = (it ->> 'product_id')::uuid), 0);
      if v_cost < 0 then raise exception 'INVALID_COST'; end if;
    end if;
    v_val := round(v_qty * v_cost, 3);
    insert into public.stock_adjustment_items (adjustment_id, product_id, qty, unit_cost, line_value)
    values (v_id, (it ->> 'product_id')::uuid, v_qty, v_cost, v_val);
    insert into public.stock_movements (branch_id, product_id, movement_type, qty_in, qty_out, unit_cost, ref_type, ref_id, note)
    values (v_branch, (it ->> 'product_id')::uuid,
            (case when v_kind = 'opening' then 'opening' else 'adjustment' end)::public.movement_type,
            case when v_kind = 'decrease' then 0 else v_qty end, case when v_kind = 'decrease' then v_qty else 0 end,
            v_cost, 'stock_adjustments', v_id, coalesce(nullif(p ->> 'reason', ''), v_no));
    v_total := v_total + v_val;
  end loop;

  update public.stock_adjustments set total_value = v_total where id = v_id;

  if v_kind <> 'opening' then
    perform public.internal_post_je('stock_adjustments', v_id::text, 'post', v_date, v_branch,
      case v_kind when 'increase' then 'تسوية مخزون بالزيادة ' else 'تسوية مخزون بالعجز ' end || v_no || coalesce(' — ' || nullif(p ->> 'reason', ''), ''),
      case v_kind when 'increase' then jsonb_build_array(
          public.internal_line(public.internal_acc('inventory'), v_total, 0, v_branch),
          public.internal_line(v_acc, 0, v_total, v_branch))
        else jsonb_build_array(
          public.internal_line(v_acc, v_total, 0, v_branch),
          public.internal_line(public.internal_acc('inventory'), 0, v_total, v_branch)) end);
  end if;
  return jsonb_build_object('id', v_id, 'adj_no', v_no, 'total', v_total);
end $function$;
