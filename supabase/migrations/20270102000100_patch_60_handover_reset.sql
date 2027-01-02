-- patch_60: تصفير بيانات التجربة قبل التسليم بطلب صاحب النظام (2027-01-02). يبقى حساب مدير النظام والإعدادات.
-- يُحذف: المنتجات وتصنيفاتها، العملاء، الموردون، الفواتير، المخزون، الصندوق، القيود، الموظفون، السجلات، والفروع عدا المخزن الرئيسي.
-- يبقى: مدير النظام وأجهزته، الأدوار والصلاحيات، الإعدادات، بيانات الشركة، دليل الحسابات، طرق الدفع، الوحدات، الضرائب، العملات.
-- يعمل مرة واحدة فقط: بعد 2027-01-03 لا يفعل شيئاً، فلا يمسّ خادماً جديداً ولا نسخة مستعادة.
do $$
declare
  v_keep uuid[]; v_main uuid; v_tables text; t text; v_left text; n bigint;
  c_keep constant text[] := array['roles','permissions','role_permissions','accounts','account_mappings','payment_methods','units','tax_rates',
    'settings','sod_policies','expense_categories','income_types','leave_types','asset_categories','currencies','company_profile','app_release',
    'inventory_color_rules',
    -- تُنظَّف صفوفها بالحذف لأن جداول باقية ترتبط بها
    'branches','profiles','employees','user_devices','push_tokens'];
begin
  if now() >= timestamptz '2027-01-03 00:00+03' then raise notice 'reset window closed'; return; end if;

  select array_agg(p.id) into v_keep from public.profiles p join public.roles r on r.id = p.role_id join auth.users u on u.id = p.id where r.code = 'super_admin';
  if coalesce(cardinality(v_keep), 0) = 0 then raise exception 'NO_ADMIN_ACCOUNT'; end if;
  select id into v_main from public.branches where type = 'main_warehouse' order by created_at limit 1;
  if v_main is null then raise exception 'NO_MAIN_WAREHOUSE'; end if;

  foreach t in array array['branches','profiles','employees','settings','inventory_color_rules','user_devices','push_tokens'] loop
    execute format('alter table public.%I disable trigger user', t);
  end loop;

  update public.profiles set employee_id = null, branch_id = v_main where id = any(v_keep);
  update public.branches set manager_id = null where manager_id is not null;

  -- كل جدول ليس في قائمة الإبقاء يُفرَّغ، ومنه ما يُضاف لاحقاً
  select string_agg(format('public.%I', c.relname), ', ') into v_tables
    from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind in ('r','p') and not c.relispartition and c.relname <> all(c_keep);
  execute 'truncate table ' || v_tables || ' restart identity';

  delete from public.employees;
  delete from public.user_devices where user_id <> all(v_keep);
  delete from public.push_tokens where user_id <> all(v_keep);
  delete from public.settings where branch_id is not null and branch_id <> v_main;
  delete from public.inventory_color_rules where branch_id is not null and branch_id <> v_main;
  delete from public.profiles where id <> all(v_keep);
  delete from auth.users where id <> all(v_keep);
  delete from public.branches where id <> v_main;

  foreach t in array array['branches','profiles','employees','settings','inventory_color_rules','user_devices','push_tokens'] loop
    execute format('alter table public.%I enable trigger user', t);
  end loop;

  -- ترقيم المنتجات والشكاوى يبدأ من أوله
  for t in select c.relname from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind = 'S' loop
    execute format('alter sequence public.%I restart', t);
  end loop;

  -- صور المنتجات والمرفقات
  perform set_config('storage.allow_delete_query', 'true', true);
  delete from storage.objects where bucket_id in ('product-images', 'attachments');

  -- تحقّق قبل التثبيت: أي بقايا تلغي العملية كلها
  for t in select c.relname from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind in ('r','p') and c.relname <> all(c_keep) loop
    execute format('select count(*) from public.%I', t) into n;
    if n > 0 then v_left := concat_ws(', ', v_left, t || '=' || n); end if;
  end loop;
  if v_left is not null then raise exception 'RESET_LEFTOVERS %', v_left; end if;
  if exists (select 1 from pg_trigger g join pg_class c on c.oid = g.tgrelid where c.relnamespace = 'public'::regnamespace and not g.tgisinternal and g.tgenabled = 'D') then
    raise exception 'RESET_TRIGGER_DISABLED'; end if;

  insert into public.audit_logs(user_name, module, action, table_name, summary)
  values ('النظام', 'settings', 'reset', null, 'تصفير بيانات التجربة قبل التسليم مع إبقاء حساب مدير النظام والإعدادات');
end $$;
