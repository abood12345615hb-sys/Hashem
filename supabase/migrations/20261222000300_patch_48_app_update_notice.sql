-- patch 48: إشعار تلقائي بتوفر تحديث لتطبيقي Windows و Android.
-- 1) قاعدة البيانات تسأل GitHub كل 10 دقائق عن آخر إصدار منشور (pg_net + pg_cron).
-- 2) عند صدور إصدار جديد: إشعار واحد لكل مستخدم لديه جهاز بنسخة أقدم (يصل كإشعار هاتف أيضاً عبر send-push).
-- 3) التطبيق يبلّغ عن نسخته عند كل تشغيل (fn_app_version_check) ويحصل على رقم آخر إصدار ليعرض التحديث.
alter table public.user_devices add column if not exists app_version text;
alter table public.user_devices add column if not exists update_notified text;

create table if not exists public.app_release (
  id boolean primary key default true check (id),
  version text check (version ~ '^[0-9]{1,4}\.[0-9]{1,4}\.[0-9]{1,4}$'),
  published_at timestamptz,
  request_id bigint,
  checked_at timestamptz
);
alter table public.app_release enable row level security;
revoke all on public.app_release from anon, authenticated;
insert into public.app_release (id) values (true) on conflict do nothing;

-- '9.10.0' أحدث من '9.9.3': المقارنة رقمية لا نصية. النسخة غير المعروفة تُعد قديمة (الإصدارات السابقة لا تبلّغ عن نفسها)
create or replace function public.internal_version_older(p_version text, p_latest text)
 returns boolean language sql immutable set search_path to 'public'
as $function$
  select p_latest is not null
     and coalesce(string_to_array(substring(p_version from '^[0-9]{1,4}\.[0-9]{1,4}\.[0-9]{1,4}'), '.')::int[], '{0}')
         < string_to_array(p_latest, '.')::int[]
$function$;

-- إشعار واحد لكل مستخدم ولكل إصدار، مهما كان عدد أجهزته القديمة
create or replace function public.internal_notify_app_update(p_user uuid default null)
 returns integer language plpgsql security definer set search_path to 'public'
as $function$
declare v_latest text; v_users uuid[];
begin
  select version into v_latest from public.app_release;
  if v_latest is null then return 0; end if;
  with due as (
    update public.user_devices d set update_notified = v_latest
     where d.platform in ('windows-app', 'android-app')
       and d.status = 'trusted' and d.last_seen > now() - interval '60 days'
       and (p_user is null or d.user_id = p_user)
       and d.update_notified is distinct from v_latest
       and public.internal_version_older(coalesce(d.app_version, substring(d.user_agent from 'HashimERP/([0-9.]+)')), v_latest)
    returning d.user_id)
  select array_agg(distinct due.user_id) into v_users
    from due join public.profiles p on p.id = due.user_id and p.is_active
   where not exists (select 1 from public.notifications n
                      where n.user_id = due.user_id and n.type = 'app_update' and n.title like '%' || v_latest);
  if v_users is null then return 0; end if;
  insert into public.notifications (user_id, type, title, body)
  select u, 'app_update', 'يتوفر تحديث جديد للتطبيق — الإصدار ' || v_latest,
         'افتح قائمة «تنزيل التطبيق» أعلى الشاشة، نزّل نسخة جهازك وثبّتها فوق الحالية. بياناتك محفوظة.'
    from unnest(v_users) u;
  return cardinality(v_users);
end $function$;

-- pg_net غير متزامن: كل تشغيل يقرأ رد الطلب السابق ثم يرسل طلباً جديداً
create or replace function public.fn_app_release_poll()
 returns text language plpgsql security definer set search_path to 'public'
as $function$
declare s public.app_release%rowtype; v_status int; v_body text; j jsonb; v text;
begin
  select * into s from public.app_release for update;
  if s.request_id is not null then
    select status_code, content into v_status, v_body from net._http_response where id = s.request_id;
    if v_status = 200 then
      j := v_body::jsonb;
      v := ltrim(j ->> 'tag_name', 'v');
      -- لا يُعلن الإصدار إلا بعد اكتمال رفع ملفات التنزيل الثلاثة
      if v ~ '^[0-9]{1,4}\.[0-9]{1,4}\.[0-9]{1,4}$' and not coalesce((j ->> 'draft')::boolean, false)
         and (select count(*) from jsonb_array_elements(j -> 'assets') a
               where a ->> 'name' in ('HashimERP-Setup.exe', 'HashimERP-arm64.apk', 'HashimERP-armv7.apk')
                 and a ->> 'state' = 'uploaded') = 3
         and public.internal_version_older(s.version, v) then
        update public.app_release set version = v, published_at = (j ->> 'published_at')::timestamptz;
        s.version := v;
        perform public.internal_notify_app_update();
      end if;
    end if;
  end if;
  update public.app_release set checked_at = now(), request_id = net.http_get(
    'https://api.github.com/repos/abood12345615hb-sys/Hashem/releases/latest',
    headers := '{"User-Agent":"hashim-erp","Accept":"application/vnd.github+json"}'::jsonb);
  return s.version;
end $function$;

-- يستدعيها التطبيق بعد الدخول وكل فترة: تسجّل نسخة الجهاز وتعيد رقم آخر إصدار
create or replace function public.fn_app_version_check(p_device_id text, p_version text)
 returns jsonb language plpgsql security definer set search_path to 'public'
as $function$
declare v_uid uuid := auth.uid(); v_latest text;
begin
  if v_uid is null then raise exception 'FORBIDDEN'; end if;
  select version into v_latest from public.app_release;
  if p_version ~ '^[0-9]{1,4}\.[0-9]{1,4}\.[0-9]{1,4}$' then
    update public.user_devices set app_version = p_version
     where user_id = v_uid and device_id = p_device_id and app_version is distinct from p_version;
    perform public.internal_notify_app_update(v_uid);
    -- حدّث كل أجهزته: إشعار التحديث لم يعد مطلوباً
    if not exists (select 1 from public.user_devices d
                    where d.user_id = v_uid and d.platform in ('windows-app', 'android-app') and d.update_notified = v_latest
                      and public.internal_version_older(d.app_version, v_latest)) then
      update public.notifications set is_read = true where user_id = v_uid and type = 'app_update' and not is_read;
    end if;
  end if;
  return jsonb_build_object('latest', v_latest);
end $function$;

revoke all on function public.internal_version_older(text, text), public.internal_notify_app_update(uuid),
  public.fn_app_release_poll(), public.fn_app_version_check(text, text) from public, anon, authenticated;
grant execute on function public.fn_app_version_check(text, text) to authenticated;
