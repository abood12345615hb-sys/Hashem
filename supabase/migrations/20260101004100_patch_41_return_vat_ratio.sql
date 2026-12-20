-- Patch 41 — ضريبة المرتجع بعد إصلاح patch 40
-- مبلغ المرتجع صار حصة البند من صافي الفاتورة (بعد خصم الفاتورة)، والضريبة كانت تُحسب بنسبة
-- tax_amount / line_total (بسط بعد الخصم ومقام قبله) فتنقص ضريبة المرتجع في الفواتير المخصومة.
-- المبلغ المسترد شامل للضريبة دائماً، فضريبته = المبلغ × النسبة ÷ (100 + النسبة) — صحيح بخصم أو بدونه.
create or replace function public.internal_post_sales_return(p_ret uuid)
returns void language plpgsql security definer set search_path = public as $function$
declare s public.sales_returns%rowtype; v_gross numeric; v_tax numeric; v_cost numeric; v_net numeric;
begin
  select * into s from public.sales_returns where id = p_ret;
  if not found or s.status <> 'posted' then return; end if;

  select coalesce(sum(sri.refund_amount), 0),
         coalesce(sum(case when coalesce(sii.tax_rate, 0) > 0
                      then sri.refund_amount * sii.tax_rate / (100 + sii.tax_rate) else 0 end), 0),
         coalesce(sum(case when sri.condition = 'resalable' then sri.qty * sii.unit_cost else 0 end), 0)
    into v_gross, v_tax, v_cost
    from public.sales_return_items sri
    join public.sales_invoice_items sii on sii.id = sri.invoice_item_id
   where sri.return_id = p_ret;
  v_tax := round(v_tax, 3); v_cost := round(v_cost, 3); v_net := v_gross - v_tax;

  perform public.internal_post_je('sales_returns', p_ret::text, 'return', s.return_date::date, s.branch_id,
    'مرتجع مبيعات ' || s.return_no,
    jsonb_build_array(
      public.internal_line(public.internal_acc('sales_returns'), v_net, 0, s.branch_id),
      public.internal_line(public.internal_acc('vat_output'), v_tax, 0, s.branch_id),
      public.internal_line(public.internal_method_acc(s.refund_method_id), 0, v_gross - s.credit_amount, s.branch_id, 'رد قيمة المرتجع'),
      public.internal_line(public.internal_acc('receivables'), 0, s.credit_amount, s.branch_id, 'خصم المرتجع من الذمة', 'customer', s.customer_id),
      public.internal_line(public.internal_acc('inventory'), v_cost, 0, s.branch_id),
      public.internal_line(public.internal_acc('cogs'), 0, v_cost, s.branch_id)));
end $function$;
