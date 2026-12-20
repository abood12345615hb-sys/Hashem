-- ═══════════════════════════════════════════════════════════════════════════
-- Patch 40 — إصلاح حساب مبلغ المرتجع
--   الخطأ: المرتجع كان يُعيد سعر الصنف كاملاً (line_total) ويتجاهل خصم الفاتورة العام،
--          فيُسترد للعميل أكثر مما دفع (مثال: دفع 63 من 125، وأرجع ما قيمته 52 فاسترد 52 بدل 26.208).
--   الإصلاح:
--     • مبلغ كل بند مرتجع = نصيبه من صافي الفاتورة: line_total/qty × الكمية × (صافي الفاتورة ÷ مجموع البنود)
--     • مجموع المرتجعات لا يتجاوز صافي الفاتورة أبداً، وعند إرجاع آخر صنف يُسترد الباقي بالضبط (بلا فروق تقريب)
--   المرتجعات السابقة لا تُعدَّل.
-- ═══════════════════════════════════════════════════════════════════════════
create or replace function public.fn_post_sales_return(p jsonb)
returns jsonb language plpgsql security definer set search_path = public as $function$
declare
  v_inv public.sales_invoices%rowtype; v_shift public.shifts%rowtype;
  v_ret uuid; v_ret_no text; it jsonb; ii public.sales_invoice_items%rowtype;
  v_qty numeric; v_prev numeric; v_amt numeric; v_total numeric := 0; v_cond public.item_condition;
  v_method uuid := nullif(p ->> 'refund_method_id', '')::uuid; v_all boolean; v_credit numeric := 0;
  v_lines numeric; v_factor numeric; v_prev_refunds numeric; v_cap numeric; v_last_item uuid;
begin
  if not public.has_permission('returns','create') then raise exception 'FORBIDDEN'; end if;
  select * into v_inv from public.sales_invoices where id = (p ->> 'invoice_id')::uuid for update;
  if not found or v_inv.status = 'cancelled' then raise exception 'INVALID_INVOICE'; end if;
  if not public.can_access_branch(v_inv.branch_id) then raise exception 'FORBIDDEN_BRANCH'; end if;
  select * into v_shift from public.shifts where user_id = auth.uid() and status = 'open';
  if not found then raise exception 'NO_OPEN_SHIFT'; end if;
  if jsonb_array_length(coalesce(p -> 'items', '[]'::jsonb)) = 0 then raise exception 'EMPTY_RETURN'; end if;

  -- نسبة صافي الفاتورة إلى مجموع بنودها (خصم الفاتورة العام يُوزَّع على البنود بالتناسب)
  select coalesce(sum(line_total), 0) into v_lines from public.sales_invoice_items where invoice_id = v_inv.id;
  v_factor := case when v_lines > 0 then greatest(v_inv.total, 0) / v_lines else 0 end;
  -- ما استُرد سابقاً من هذه الفاتورة
  select coalesce(sum(refund_amount), 0) into v_prev_refunds
    from public.sales_returns where invoice_id = v_inv.id and status = 'posted';

  insert into public.sales_returns (invoice_id, branch_id, customer_id, shift_id, refund_method_id, reason, status, approved_by)
  values (v_inv.id, v_inv.branch_id, v_inv.customer_id, v_shift.id, v_method, p ->> 'reason', 'posted', auth.uid())
  returning id, return_no into v_ret, v_ret_no;

  for it in select * from jsonb_array_elements(p -> 'items') loop
    select * into ii from public.sales_invoice_items
     where id = (it ->> 'invoice_item_id')::uuid and invoice_id = v_inv.id;
    if not found then raise exception 'ITEM_NOT_IN_INVOICE'; end if;
    v_qty := (it ->> 'qty')::numeric;
    if v_qty is null or v_qty <= 0 then raise exception 'INVALID_QTY'; end if;

    select coalesce(sum(sri.qty), 0) into v_prev
      from public.sales_return_items sri join public.sales_returns sr on sr.id = sri.return_id
     where sri.invoice_item_id = ii.id and sr.status = 'posted';
    if v_prev + v_qty > ii.qty then raise exception 'RETURN_EXCEEDS_SOLD'; end if;

    v_amt  := round(ii.line_total / ii.qty * v_qty * v_factor, 3);
    v_cond := coalesce(nullif(it ->> 'condition', ''), 'resalable')::public.item_condition;

    insert into public.sales_return_items (return_id, invoice_item_id, product_id, qty, reason, condition, refund_amount)
    values (v_ret, ii.id, ii.product_id, v_qty, it ->> 'reason', v_cond, v_amt)
    returning id into v_last_item;

    if v_cond = 'resalable' then
      insert into public.stock_movements (branch_id, product_id, movement_type, qty_in, unit_cost, ref_type, ref_id)
      values (v_inv.branch_id, ii.product_id, 'sale_return', v_qty, ii.unit_cost, 'sales_returns', v_ret);
    else
      insert into public.damaged_items (branch_id, product_id, qty, unit_cost, reason, source_type, source_id)
      values (v_inv.branch_id, ii.product_id, v_qty, ii.unit_cost, coalesce(it ->> 'reason', p ->> 'reason'), 'sales_return', v_ret);
    end if;
    v_total := v_total + v_amt;
  end loop;

  -- هل أُرجعت الفاتورة كلها الآن؟
  select not exists (
    select 1 from public.sales_invoice_items sii
     where sii.invoice_id = v_inv.id
       and sii.qty > coalesce((select sum(sri.qty)
                                 from public.sales_return_items sri
                                 join public.sales_returns sr on sr.id = sri.return_id
                                where sri.invoice_item_id = sii.id and sr.status = 'posted'), 0))
    into v_all;

  -- سقف: مجموع المرتجعات = صافي الفاتورة كحد أقصى؛ وعند إرجاع الكل يُسترد الباقي بالضبط
  v_cap := greatest(greatest(v_inv.total, 0) - v_prev_refunds, 0);
  if (v_all or v_total > v_cap) and v_total <> v_cap then
    if v_total > v_cap and v_total > 0 then
      -- تخفيض متناسب لكل بنود هذا المرتجع (القيد المحاسبي يجمع مبالغ البنود)
      update public.sales_return_items set refund_amount = round(refund_amount * v_cap / v_total, 3) where return_id = v_ret;
    end if;
    -- فرق التقريب (أو باقي الفاتورة عند إرجاع الكل) على آخر بند
    update public.sales_return_items
       set refund_amount = greatest(refund_amount + (v_cap - (select coalesce(sum(refund_amount), 0) from public.sales_return_items where return_id = v_ret)), 0)
     where id = v_last_item;
    v_total := v_cap;
  end if;

  if v_inv.customer_id is not null and v_inv.remaining > 0 then
    v_credit := least(v_total, v_inv.remaining);
    update public.sales_invoices set remaining = remaining - v_credit where id = v_inv.id;
  end if;

  update public.sales_returns set refund_amount = v_total, credit_amount = v_credit where id = v_ret;

  if v_total - v_credit > 0 then
    insert into public.cash_transactions (branch_id, shift_id, payment_method_id, tx_type, direction, amount, ref_type, ref_id)
    values (v_inv.branch_id, v_shift.id, v_method, 'refund', 'out', v_total - v_credit, 'sales_returns', v_ret);
  end if;

  update public.sales_invoices
     set status = (case when v_all then 'returned' else 'partially_returned' end)::public.sale_status
   where id = v_inv.id;

  return jsonb_build_object('id', v_ret, 'return_no', v_ret_no, 'refund_amount', v_total - v_credit, 'credit_amount', v_credit);
end $function$;
