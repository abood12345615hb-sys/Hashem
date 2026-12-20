-- Patch 44/أ — إغلاق الدوال الداخلية أمام anon و authenticated
--   خطأ ترحيلات اليوم: Postgres يمنح EXECUTE لـ PUBLIC تلقائياً عند إنشاء الدالة،
--   و anon يرث PUBLIC، فصارت internal_allocate_customer / internal_allocate_supplier
--   قابلة للاستدعاء بلا تسجيل دخول وتعدّل أرصدة الفواتير.
do $do$
declare r record; v_n int := 0;
begin
  for r in
    select p.oid::regprocedure as sig
      from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where n.nspname = 'public'
       and p.proname in (
         -- دوال اليوم (patch 42/43)
         'internal_allocate_customer', 'internal_allocate_supplier', 'internal_adjustment_account_ok',
         'internal_default_cash_method', 'internal_integrity_guard',
         'trg_cash_tx_default_method', 'trg_supplier_payment_autoalloc',
         -- دوال قديمة مكشوفة لـ anon بلا داعٍ
         'internal_attachment_module', 'trg_notifications_auto_priority')
  loop
    execute format('revoke all on function %s from public, anon, authenticated', r.sig);
    v_n := v_n + 1;
  end loop;
  raise notice 'revoked on % functions', v_n;
end $do$;

-- دوال المحفّزات لا تُستدعى يدوياً أبداً: أغلقها كلها
do $do$
declare r record; v_n int := 0;
begin
  for r in
    select p.oid::regprocedure as sig
      from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where n.nspname = 'public' and p.prorettype = 'trigger'::regtype
       and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute'))
  loop
    execute format('revoke all on function %s from public, anon, authenticated', r.sig);
    v_n := v_n + 1;
  end loop;
  raise notice 'revoked on % trigger functions', v_n;
end $do$;

-- internal_manager_roles: تثبيت search_path (تحذير مدقق Supabase)
do $do$
declare v_def text;
begin
  select pg_get_functiondef(p.oid) into v_def from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname = 'internal_manager_roles';
  if v_def is not null and v_def !~* 'SET search_path' then
    execute replace(v_def, E'AS $function$', E'SET search_path TO ''public''\nAS $function$');
  end if;
end $do$;

-- التحقق
select p.proname,
       has_function_privilege('anon', p.oid, 'execute') anon_exec,
       has_function_privilege('authenticated', p.oid, 'execute') auth_exec
  from pg_proc p join pg_namespace n on n.oid = p.pronamespace
 where n.nspname = 'public'
   and p.proname in ('internal_allocate_customer','internal_allocate_supplier','internal_adjustment_account_ok',
                     'internal_default_cash_method','internal_integrity_guard','trg_cash_tx_default_method',
                     'trg_supplier_payment_autoalloc','internal_attachment_module','trg_notifications_auto_priority')
 order by 1;
