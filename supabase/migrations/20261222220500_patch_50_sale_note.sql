-- patch 50: حفظ ملاحظة نقطة البيع في الفاتورة (كانت تُرسل من الجهاز وتُهمل في الخادم)
alter table public.sales_invoices add column if not exists note text;
do $mig$
declare
  d text := pg_get_functiondef('public.fn_create_sale(jsonb)'::regprocedure);
  r text[];
  e text[][] := array[
    array[$a$prices_include_tax, tax_scope)
  values$a$, $b$prices_include_tax, tax_scope, note)
  values$b$],
    array[$a$case when v_card then 'payment' end)
  returning$a$, $b$case when v_card then 'payment' end, left(nullif(btrim(p ->> 'note'), ''), 500))
  returning$b$]];
begin
  foreach r slice 1 in array e loop
    if length(d) - length(replace(d, r[1], '')) <> length(r[1]) then raise exception 'patch50: %', r[1]; end if;
    d := replace(d, r[1], r[2]);
  end loop;
  execute d;
end $mig$;
