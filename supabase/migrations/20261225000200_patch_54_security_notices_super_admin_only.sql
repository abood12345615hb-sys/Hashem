-- ═════════════════════════════════════════════════════════════════════════
-- patch 54: إشعارات الدخول والتدقيق لمدير النظام فقط
--  1) «دخول من جهاز جديد» وتغيير قواعد فصل المهام: تُرسل لمدير النظام وحده (وكذلك التنبيه على الجوال)
--  2) الإشعارات السابقة من هذه الأنواع تُحجب عن بقية الأدوار دون حذفها
--  الإشعار الشخصي (تم اعتماد جهازك / تم تعديل صلاحياتك) يبقى لصاحبه. السجلات نفسها لا تتغير.
-- ═════════════════════════════════════════════════════════════════════════
do $$
declare r record; d text; n text;
begin
  for r in select * from (values
      ('fn_register_session', 'r.code in (''super_admin'', ''head_office'')', 'r.code = ''super_admin'''),
      ('fn_set_sod_all',      'array[''super_admin'',''head_office'',''accountant'']', 'array[''super_admin'']'),
      ('fn_set_sod_policy',   'array[''super_admin'',''head_office'',''accountant'']', 'array[''super_admin'']')) v(fn, a, b)
  loop
    select pg_get_functiondef(p.oid) into strict d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = r.fn;
    n := replace(d, r.a, r.b);
    if n = d and position(r.b in d) = 0 then raise exception 'patch54: % not matched', r.fn; end if;
    if n <> d then execute n; end if;
  end loop;
end $$;

drop policy if exists admin_only_types on public.notifications;
create policy admin_only_types on public.notifications as restrictive for select to authenticated
  using (user_id is not null or type not in ('security', 'sod_policy', 'integrity') or (select public.is_super_admin()));
