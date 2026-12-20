-- حارس الصلاحية: الفحص يكشف أرقاماً مجمّعة، فلا يُشغّله إلا من له صلاحية المحاسبة
--   (auth.uid() فارغ عند التشغيل الليلي من pg_cron، فيمر)
create or replace function public.internal_integrity_guard()
returns void language plpgsql stable security definer set search_path = public as $function$
begin
  if auth.uid() is not null and not public.has_permission('accounting','view') then
    raise exception 'FORBIDDEN';
  end if;
end $function$;

do $do$
declare v_def text;
begin
  select pg_get_functiondef(p.oid) into v_def from pg_proc p join pg_namespace n on n.oid=p.pronamespace
   where n.nspname='public' and p.proname='fn_integrity_check';
  v_def := replace(v_def, 'declare v_acc_recv uuid; v_acc_pay uuid; v_acc_inv uuid;
begin',
                   'declare v_acc_recv uuid; v_acc_pay uuid; v_acc_inv uuid;
begin
  perform public.internal_integrity_guard();');
  execute v_def;

  select pg_get_functiondef(p.oid) into v_def from pg_proc p join pg_namespace n on n.oid=p.pronamespace
   where n.nspname='public' and p.proname='fn_integrity_check_run';
  v_def := replace(v_def, 'declare v_rows jsonb; v_bad jsonb; v_n int; v_role uuid; v_run uuid; v_body text;
begin',
                   'declare v_rows jsonb; v_bad jsonb; v_n int; v_role uuid; v_run uuid; v_body text;
begin
  perform public.internal_integrity_guard();');
  execute v_def;
end $do$;

-- الفحص الليلي: كل يوم 02:15 بتوقيت الخادم (UTC)
select cron.unschedule(jobid) from cron.job where jobname = 'nightly_integrity_check';
select cron.schedule('nightly_integrity_check', '15 2 * * *', $$select public.fn_integrity_check_run();$$);
