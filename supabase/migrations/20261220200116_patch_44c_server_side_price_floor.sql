-- Patch 44/ج — سقف الخصم يُفرض في الخادم
--   كانت fn_create_sale تقبل unit_price و discount كما يرسلهما الجهاز ولا تتحقق إلا أنهما ليسا سالبين،
--   وسقف pos.discount_percent مطبَّق في الواجهة فقط ومخزَّن في localStorage.
--   الفحص الجديد يقيس التخفيض الفعلي مقابل سعر البيع الرسمي، فيشمل تخفيض السعر نفسه لا الخصم المعلن وحده.
do $do$
declare v_def text; v_a text; v_b text; v_c text;
begin
  select pg_get_functiondef(p.oid) into v_def from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname = 'fn_create_sale';
  if v_def is null then raise exception 'fn_create_sale not found'; end if;

  -- 1) متغيرات جديدة
  v_a := E'declare\n  v_uid uuid := auth.uid();';
  if position(v_a in v_def) = 0 then raise exception 'ANCHOR_1_NOT_FOUND'; end if;
  v_def := replace(v_def, v_a,
    E'declare\n  v_official numeric; v_offgross numeric := 0; v_maxpct numeric; v_posdisc jsonb; v_posmode text; v_floor numeric;\n  v_uid uuid := auth.uid();');

  -- 2) سعر البيع الرسمي لكل بند
  v_b := E'    v_price := coalesce((it ->> ''unit_price'')::numeric, v_prod.retail_price);';
  if position(v_b in v_def) = 0 then raise exception 'ANCHOR_2_NOT_FOUND'; end if;
  v_def := replace(v_def, v_b, v_b || E'\n'
    || E'    v_official := coalesce((select s.sell_price from public.v_current_sell_price s\n'
    || E'                             where s.branch_id = v_shift.branch_id and s.product_id = v_prod.id),\n'
    || E'                           v_prod.retail_price, 0);\n'
    || E'    v_offgross := v_offgross + v_qty * greatest(v_official, 0);');

  -- 3) الفحص بعد جمع الخصومات
  v_c := E'  v_discount := v_discount + v_header_disc;';
  if position(v_c in v_def) = 0 then raise exception 'ANCHOR_3_NOT_FOUND'; end if;
  v_def := replace(v_def, v_c, v_c || E'\n'
    || E'  -- سقف الخصم: يُقاس التخفيض الفعلي مقابل سعر البيع الرسمي\n'
    || E'  v_posdisc := coalesce((select s.value from public.settings s\n'
    || E'                          where s.key = ''pos.discount_percent'' and s.branch_id is null), ''{}''::jsonb);\n'
    || E'  v_posmode := coalesce(v_posdisc ->> ''mode'', ''cap'');\n'
    || E'  if v_posmode = ''off'' then\n'
    || E'    v_maxpct := 0;\n'
    || E'  elsif public.is_discount_manager() then\n'
    || E'    v_maxpct := null;\n'
    || E'  elsif v_posmode = ''all'' then\n'
    || E'    v_maxpct := greatest(coalesce((v_posdisc ->> ''global_percent'')::numeric, 0), 0);\n'
    || E'  elsif coalesce((v_posdisc ->> ''enabled'')::boolean, false) then\n'
    || E'    v_maxpct := greatest(coalesce((v_posdisc ->> ''percent'')::numeric, 0), 0);\n'
    || E'  else\n'
    || E'    v_maxpct := 0;\n'
    || E'  end if;\n'
    || E'  if v_maxpct is not null and v_offgross > 0 then\n'
    || E'    v_floor := v_offgross * (1 - v_maxpct / 100) - 0.005;\n'
    || E'    if (v_gross - v_discount) < v_floor then raise exception ''DISCOUNT_LIMIT_EXCEEDED''; end if;\n'
    || E'  end if;');

  execute v_def;
end $do$;

select position('DISCOUNT_LIMIT_EXCEEDED' in pg_get_functiondef(p.oid)) > 0 as guard_installed,
       position('v_current_sell_price' in pg_get_functiondef(p.oid)) > 0 as official_price_used
  from pg_proc p join pg_namespace n on n.oid = p.pronamespace
 where n.nspname = 'public' and p.proname = 'fn_create_sale';
