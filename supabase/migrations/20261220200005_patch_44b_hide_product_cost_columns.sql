-- Patch 44/ب — إخفاء سعر الشراء وسعر الجملة على مستوى العمود
--   سياسة products كانت using(true) فيقرأ أي مستخدم مسجّل cost_price مباشرة،
--   متجاوزاً صلاحية costs:view ودالة fn_product_prices المخصصة لذلك.
--   منح SELECT على مستوى الجدول يتجاوز أي منع على مستوى العمود، فيُسحب ثم يُمنح للأعمدة المسموحة.
do $do$
declare v_cols text; v_role text;
begin
  select string_agg(quote_ident(column_name), ', ' order by ordinal_position) into v_cols
    from information_schema.columns
   where table_schema = 'public' and table_name = 'products'
     and column_name not in ('cost_price', 'wholesale_price');

  foreach v_role in array array['authenticated', 'anon'] loop
    execute format('revoke select on public.products from %I', v_role);
    if v_role = 'authenticated' then
      execute format('grant select (%s) on public.products to %I', v_cols, v_role);
    end if;
  end loop;
end $do$;

-- التحقق: العمودان ممنوعان، وبقية الأعمدة متاحة
select has_column_privilege('authenticated', 'public.products', 'cost_price', 'select')      as cost_readable,
       has_column_privilege('authenticated', 'public.products', 'wholesale_price', 'select') as wholesale_readable,
       has_column_privilege('authenticated', 'public.products', 'retail_price', 'select')    as retail_readable,
       has_column_privilege('authenticated', 'public.products', 'name', 'select')            as name_readable,
       has_column_privilege('authenticated', 'public.products', 'cost_price', 'update')      as cost_writable;
