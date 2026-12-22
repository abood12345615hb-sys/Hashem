-- patch 49: ضريبة نقطة البيع على إجمالي الفاتورة حسب طريقة الدفع.
--   * الشبكة (payment_methods.type = 'bank'): دائماً. النقد والتحويل: اختياري من إعدادات الضرائب (مدير النظام)، والافتراضي بلا ضريبة.
--   * الآجل: بلا ضريبة، إلا إذا فُعّلت الضريبة على النقد والتحويل معاً فتشمل الفاتورة كلها.
--   * الشبكة: تُضاف النسبة المحددة فوق صافي الفاتورة بعد الخصم (510 ← ضريبة 25.500 ← 535.500).
--   * الدفع المختلط: الضريبة على الجزء الخاضع فقط، والمبلغ المرسل له شامل ضريبته.
--   * التطبيقات الأقدم (لا ترسل tax_on_top) تحسب الإجمالي بلا إضافة: يبقى إجماليها كما هو،
--     وتُستخرج ضريبة الشبكة من داخله حتى لا ينشأ على العميل متبقٍّ غير مقصود.
--   * tax_scope = 'payment' يميّز الفواتير بهذه القاعدة؛ المرتجع والاستبدال يعكسان ضريبتها بنسبتها الفعلية.
alter table public.sales_invoices add column if not exists tax_scope text check (tax_scope in ('payment'));

-- أنواع الدفع الخاضعة للضريبة في نقطة البيع
create or replace function public.internal_pos_tax_types()
 returns text[] language sql stable security definer set search_path to 'public'
as $function$
  select array['bank']
      || case when coalesce((s.value ->> 'cash')::boolean, false) then array['cash'] else '{}'::text[] end
      || case when coalesce((s.value ->> 'transfer')::boolean, false) then array['transfer'] else '{}'::text[] end
    from (select (select value from public.settings where key = 'tax.pos_payments' and branch_id is null) as value) s
$function$;
revoke all on function public.internal_pos_tax_types() from public, anon, authenticated;

do $mig$
declare
  r text[]; d text;
  sale text[][] := array[
    array[$a$  v_incl boolean := public.internal_prices_include_tax();
begin$a$, $b$  v_incl boolean := public.internal_prices_include_tax();
  v_ontop boolean := coalesce((p ->> 'tax_on_top')::boolean, false);
  v_card boolean; v_cardpaid numeric := 0; v_ratesum numeric := 0; v_netsum numeric := 0; v_eff numeric;
  v_types text[] := public.internal_pos_tax_types(); v_sent text[]; v_all boolean;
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
  if v_ontop then v_incl := false; end if;$b$],
    array[$a$sales_order_id, prices_include_tax)
  values$a$, $b$sales_order_id, prices_include_tax, tax_scope)
  values$b$],
    array[$a$v_order, v_incl)
  returning$a$, $b$v_order, v_incl, case when v_card then 'payment' end)
  returning$b$],
    array[$a$    v_taxtotal := v_taxtotal + v_tax;
  end loop;$a$, $b$    v_taxtotal := v_taxtotal + v_tax;
    v_ratesum := v_ratesum + v_net * v_rate;
    v_netsum := v_netsum + v_net;
  end loop;$b$],
    array[$a$  if v_header_disc > 0 and v_gross - v_linedisc > 0 then$a$, $b$  if v_card then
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
    update public.sales_invoice_items s
       set tax_rate = case when v_taxtotal > 0 then s.tax_rate else 0 end,
           tax_amount = t.tax,
           line_total = round(s.qty * s.unit_price - s.discount, 3) + case when v_ontop then t.tax else 0 end
      from (select q.id, q.tax + case when q.rn = 1 then v_taxtotal - sum(q.tax) over () else 0 end as tax
              from (select i.id, round(case when v_ratesum > 0
                                  then v_taxtotal * (i.qty * i.unit_price - i.discount) * i.tax_rate / v_ratesum else 0 end, 3) as tax,
                           row_number() over (order by (i.qty * i.unit_price - i.discount) * i.tax_rate desc, i.id) as rn
                      from public.sales_invoice_items i where i.invoice_id = v_inv) q) t
     where s.id = t.id;
  elsif v_header_disc > 0 and v_gross - v_linedisc > 0 then$b$]];
  ret text[][] := array[
    array[$a$  v_tax := round(v_tax, 3); v_cost := round(v_cost, 3);$a$, $b$  -- فاتورة بضريبة الشبكة: نصيب المرتجع من ضريبتها الفعلية
  select case when i.total > 0 then v_gross * i.tax_amount / i.total else 0 end into v_cardtax
    from public.sales_invoices i where i.id = s.invoice_id and i.tax_scope = 'payment';
  v_tax := round(coalesce(v_cardtax, v_tax), 3); v_cost := round(v_cost, 3);$b$],
    array[$a$v_cost numeric; v_net numeric;$a$, $b$v_cost numeric; v_net numeric; v_cardtax numeric;$b$]];
  ex text[][] := array[
    array[$a$v_prev_ex numeric; v_cap numeric;
begin$a$, $b$v_prev_ex numeric; v_cap numeric;
  v_rtax numeric; v_rnet numeric; v_base numeric; v_gtax numeric; v_eff numeric; v_ratesum numeric := 0;
begin$b$],
    array[$a$    v_new_total := v_new_total + v_qty * v_price + case when v_incl then 0 else v_tax end;$a$,
          $b$    v_ratesum := v_ratesum + v_qty * v_price * v_rate;
    v_new_total := v_new_total + v_qty * v_price + case when v_incl or v_inv.tax_scope = 'payment' then 0 else v_tax end;$b$],
    array[$a$  v_diff := v_new_total - v_ret_total;$a$, $b$  -- فاتورة بضريبة الشبكة: البديل يحمل ضريبة المرتجع عن القيمة المقابلة، والفرق الزائد يُضرَّب إن سُدّد بطريقة خاضعة للضريبة.
  -- (استبدال بنفس السعر = بلا فرق)
  if v_inv.tax_scope = 'payment' then
    v_base := v_new_total;
    v_eff := case when v_base > 0 then v_ratesum / v_base else 0 end;
    v_rtax := case when v_inv.total > 0 then round(v_ret_total * v_inv.tax_amount / v_inv.total, 3) else 0 end;
    if v_inv.prices_include_tax then  -- بيع من تطبيق أقدم: السعر شامل ضريبة الشبكة
      v_gtax := case when v_ret_total > 0 then round(least(v_base, v_ret_total) * v_rtax / v_ret_total, 3) else 0 end;
      if v_base > v_ret_total and exists (select 1 from public.payment_methods where id = v_method and type::text = any (public.internal_pos_tax_types())) then
        v_gtax := v_gtax + round((v_base - v_ret_total) * v_eff / (100 + v_eff), 3);
      end if;
    else
      v_rnet := v_ret_total - v_rtax;
      if v_base >= v_rnet then
        v_gtax := v_rtax + case when exists (select 1 from public.payment_methods where id = v_method and type::text = any (public.internal_pos_tax_types()))
                                then round((v_base - v_rnet) * v_eff / 100, 3) else 0 end;
      else
        v_gtax := round(v_base * v_rtax / v_rnet, 3);
      end if;
      v_new_total := v_base + v_gtax;
    end if;
    update public.exchange_items e set tax_amount = t.tax
      from (select q.id, q.tax + case when q.rn = 1 then v_gtax - sum(q.tax) over () else 0 end as tax
              from (select i.id, round(case when v_base > 0 then v_gtax * i.qty * i.unit_price / v_base else 0 end, 3) as tax,
                           row_number() over (order by i.qty * i.unit_price desc, i.id) as rn
                      from public.exchange_items i where i.exchange_id = v_ex and i.direction = 'given') q) t
     where e.id = t.id;
  end if;

  v_diff := v_new_total - v_ret_total;$b$]];
  adm text[][] := array[
    array[$a$  if k = 'tax.prices_include' and not$a$, $b$  if k in ('tax.prices_include', 'tax.pos_payments') and not$b$],
    array[$a$  return coalesce(new, old);
end$a$, $b$  if tg_op <> 'DELETE' and k = 'tax.pos_payments' then
    perform public.internal_notify('tax_mode', 'تغيير ضريبة نقطة البيع',
      'النقد: ' || case when coalesce((new.value ->> 'cash')::boolean, false) then 'بضريبة' else 'بدون ضريبة' end ||
      ' · التحويل: ' || case when coalesce((new.value ->> 'transfer')::boolean, false) then 'بضريبة' else 'بدون ضريبة' end || ' · الشبكة: بضريبة',
      'settings', new.id, null, array['super_admin','head_office','accountant']);
  end if;

  return coalesce(new, old);
end$b$]];
  pex text[][] := array[
    array[$a$  v_ret_net := x.returned_total - v_ret_tax;$a$, $b$  select case when i.total > 0 then round(x.returned_total * i.tax_amount / i.total, 3) else 0 end into v_cardtax
    from public.sales_invoices i where i.id = x.original_invoice_id and i.tax_scope = 'payment';
  v_ret_tax := coalesce(v_cardtax, v_ret_tax);
  v_ret_net := x.returned_total - v_ret_tax;$b$],
    array[$a$v_lines jsonb; v_gt numeric;$a$, $b$v_lines jsonb; v_gt numeric; v_cardtax numeric;$b$]];
begin
  d := pg_get_functiondef('public.fn_create_sale(jsonb)'::regprocedure);
  foreach r slice 1 in array sale loop
    if length(d) - length(replace(d, r[1], '')) <> length(r[1]) then raise exception 'patch49 sale: %', r[1]; end if;
    d := replace(d, r[1], r[2]);
  end loop; execute d;
  d := pg_get_functiondef('public.internal_post_sales_return(uuid)'::regprocedure);
  foreach r slice 1 in array ret loop
    if length(d) - length(replace(d, r[1], '')) <> length(r[1]) then raise exception 'patch49 return: %', r[1]; end if;
    d := replace(d, r[1], r[2]);
  end loop; execute d;
  d := pg_get_functiondef('public.fn_post_exchange(jsonb)'::regprocedure);
  foreach r slice 1 in array ex loop
    if length(d) - length(replace(d, r[1], '')) <> length(r[1]) then raise exception 'patch49 exchange: %', r[1]; end if;
    d := replace(d, r[1], r[2]);
  end loop; execute d;
  d := pg_get_functiondef('public.internal_post_exchange(uuid)'::regprocedure);
  foreach r slice 1 in array pex loop
    if length(d) - length(replace(d, r[1], '')) <> length(r[1]) then raise exception 'patch49 post exchange: %', r[1]; end if;
    d := replace(d, r[1], r[2]);
  end loop; execute d;
  d := pg_get_functiondef('public.trg_settings_admin_only()'::regprocedure);
  foreach r slice 1 in array adm loop
    if length(d) - length(replace(d, r[1], '')) <> length(r[1]) then raise exception 'patch49 settings: %', r[1]; end if;
    d := replace(d, r[1], r[2]);
  end loop; execute d;
end $mig$;
