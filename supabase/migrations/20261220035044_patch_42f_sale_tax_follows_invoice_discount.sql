-- Patch 42/و — خصم الفاتورة العام يُقلّص وعاء الضريبة أيضاً
--   كان التقليص يُطبَّق على الأسعار الشاملة للضريبة فقط؛ فلو صارت الأسعار غير شاملة
--   تبقى الضريبة محسوبة قبل الخصم فتزيد عن المستحق.
do $do$
declare v_def text; v_old text; v_new text; v_out text;
begin
  select pg_get_functiondef(p.oid) into v_def
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname = 'fn_create_sale';
  if v_def is null then raise exception 'fn_create_sale not found'; end if;

  v_old := $old$  v_discount := v_discount + v_header_disc;
  v_total := case when v_incl then v_gross - v_discount else v_gross - v_discount + v_taxtotal end;
  if v_total < 0 then raise exception 'INVALID_TOTAL'; end if;
  if v_incl and v_header_disc > 0 and v_gross - v_linedisc > 0 then
    v_factor := v_total / (v_gross - v_linedisc);
    v_taxtotal := round(v_taxtotal * v_factor, 3);
    update public.sales_invoice_items set tax_amount = round(tax_amount * v_factor, 3) where invoice_id = v_inv;
  end if;
  v_subtotal := case when v_incl then v_gross - v_taxtotal else v_gross end;$old$;

  v_new := $new$  v_discount := v_discount + v_header_disc;
  -- خصم الفاتورة العام يُقلّص وعاء الضريبة أيضاً
  if v_header_disc > 0 and v_gross - v_linedisc > 0 then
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
  v_subtotal := case when v_incl then v_gross - v_taxtotal else v_gross end;$new$;

  if position(v_old in v_def) = 0 then raise exception 'PATCH_ANCHOR_NOT_FOUND'; end if;
  v_out := replace(v_def, v_old, v_new);
  execute v_out;
end $do$;
