-- Patch 42/ب — مرتجع المشتريات
--   1) إخراج المخزون بتكلفة الطبقة الصافية (بدون ضريبة) بدل السعر الشامل للضريبة
--   2) مبلغ المرتجع للمورد = نصيب البند من صافي الفاتورة (يراعي خصم الفاتورة ومصاريفها)
--   3) إنقاص المتبقي على فاتورة المورد حتى لا تُدفع مرة أخرى
create or replace function public.fn_post_purchase_return(p jsonb)
returns jsonb language plpgsql security definer set search_path = public as $function$
declare
  v_inv public.purchase_invoices%rowtype; v_ret uuid; v_no text; it jsonb;
  v_pi public.purchase_invoice_items%rowtype; v_qty numeric; v_prev numeric;
  v_net_cost numeric; v_credit numeric; v_total numeric := 0; v_layer uuid;
  v_lines numeric; v_factor numeric; v_new_rem numeric;
begin
  if not public.has_permission('purchases','update') then raise exception 'FORBIDDEN'; end if;
  select * into v_inv from public.purchase_invoices where id = (p ->> 'invoice_id')::uuid for update;
  if not found or v_inv.status <> 'posted' then raise exception 'INVALID_INVOICE'; end if;
  if not public.can_access_branch(v_inv.branch_id) then raise exception 'FORBIDDEN_BRANCH'; end if;
  if jsonb_array_length(coalesce(p -> 'items', '[]'::jsonb)) = 0 then raise exception 'EMPTY_RETURN'; end if;

  -- نسبة صافي الفاتورة إلى مجموع بنودها (خصم الفاتورة ومصاريفها الإضافية موزَّعة بالتناسب)
  select coalesce(sum(line_total), 0) into v_lines from public.purchase_invoice_items where invoice_id = v_inv.id;
  v_factor := case when v_lines > 0 then greatest(v_inv.total, 0) / v_lines else 1 end;

  insert into public.purchase_returns (invoice_id, supplier_id, branch_id, reason, status)
  values (v_inv.id, v_inv.supplier_id, v_inv.branch_id, p ->> 'reason', 'posted')
  returning id, return_no into v_ret, v_no;

  for it in select * from jsonb_array_elements(p -> 'items') loop
    select * into v_pi from public.purchase_invoice_items
     where invoice_id = v_inv.id and product_id = (it ->> 'product_id')::uuid;
    if not found then raise exception 'ITEM_NOT_IN_INVOICE'; end if;
    v_qty := (it ->> 'qty')::numeric;
    if v_qty is null or v_qty <= 0 then raise exception 'INVALID_QTY'; end if;

    select coalesce(sum(pri.qty), 0) into v_prev
      from public.purchase_return_items pri join public.purchase_returns pr on pr.id = pri.return_id
     where pr.invoice_id = v_inv.id and pri.product_id = v_pi.product_id and pr.status = 'posted';
    if v_prev + v_qty > v_pi.qty then raise exception 'RETURN_EXCEEDS_SOLD'; end if;

    -- تكلفة الطبقة: صافي بدون ضريبة وبعد خصم البند (نفس ما دخل به المخزون)
    v_net_cost := round((v_pi.qty * v_pi.unit_cost - v_pi.discount) / v_pi.qty, 3);
    -- ما يُخصم من حساب المورد: شامل الضريبة ومضروب بمعامل الفاتورة
    v_credit := round(v_pi.line_total / v_pi.qty * v_qty * v_factor, 3);

    insert into public.purchase_return_items (return_id, product_id, qty, unit_cost, line_total)
    values (v_ret, v_pi.product_id, v_qty, v_net_cost, v_credit);

    v_layer := null;
    select id into v_layer from public.stock_layers
     where branch_id = v_inv.branch_id and product_id = v_pi.product_id
       and purchase_price = v_net_cost
       and (qty_on_hand - qty_reserved) >= v_qty
     limit 1;
    insert into public.stock_movements (branch_id, product_id, movement_type, qty_out, unit_cost, layer_id, ref_type, ref_id)
    values (v_inv.branch_id, v_pi.product_id, 'purchase_return', v_qty, v_net_cost, v_layer, 'purchase_returns', v_ret);
    v_total := v_total + v_credit;
  end loop;

  v_total := round(v_total, 3);
  update public.purchase_returns set total = v_total where id = v_ret;

  -- إنقاص المتبقي على فاتورة المورد
  v_new_rem := greatest(coalesce(v_inv.remaining, 0) - v_total, 0);
  update public.purchase_invoices
     set remaining = v_new_rem,
         remaining_fc = case when remaining_fc is not null and coalesce(exchange_rate, 0) > 0
                             then greatest(remaining_fc - round(v_total / exchange_rate, 3), 0)
                             else remaining_fc end,
         payment_status = (case when v_new_rem <= 0.0005 then 'paid'
                                when coalesce(paid_amount, 0) > 0 then 'partial'
                                else 'unpaid' end)::public.pay_status
   where id = v_inv.id;

  return jsonb_build_object('id', v_ret, 'return_no', v_no, 'total', v_total);
end $function$;
