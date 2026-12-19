-- ═══════════════════════════════════════════════════════════════════════════
-- Patch 37 — إشعارات تصل والتطبيق مغلق (Firebase Cloud Messaging)
--   • push_tokens: رمز الإشعار لكل جهاز (Android / iOS / الويب) مرتبط بالمستخدم
--   • fn_register_push_token / fn_unregister_push_token: يسجّل التطبيق جهازه بعد الدخول ويحذفه عند الخروج
--   • internal_push_targets: من يجب أن يصله الإشعار (نفس منطق ظهوره في جرس الإشعارات)
--   • محفّز على notifications يستدعي دالة send-push (Edge Function) عبر pg_net لكل إشعار جديد
--
-- لا أسرار في قاعدة البيانات: الدالة send-push تقبل فقط إشعاراً أُنشئ خلال آخر 10 دقائق ولم يُرسل بعد
-- (عمود pushed_at يُعلَّم ذرّياً)، فلا يستطيع أحد إرسال إشعار من خارج النظام ولا تكراره.
-- إن لم يُضبط سرّ FIREBASE_SERVICE_ACCOUNT في الدالة فإنها تتجاهل الطلب بهدوء.
-- ═══════════════════════════════════════════════════════════════════════════

create extension if not exists pg_net with schema extensions;

-- ─── رموز الأجهزة ───
create table if not exists public.push_tokens (
  token        text primary key check (length(token) between 20 and 4096),
  user_id      uuid not null references public.profiles(id) on delete cascade,
  platform     text not null check (platform in ('android', 'ios', 'web')),
  user_agent   text,
  created_at   timestamptz not null default now(),
  last_seen_at timestamptz not null default now()
);
create index if not exists push_tokens_user_idx on public.push_tokens (user_id);

alter table public.push_tokens enable row level security;
-- المستخدم يرى أجهزته فقط؛ الكتابة عبر الدوال أدناه فقط
drop policy if exists sel on public.push_tokens;
create policy sel on public.push_tokens for select to authenticated using (user_id = (select auth.uid()));
revoke insert, update, delete, truncate on public.push_tokens from anon, authenticated;

create or replace function public.fn_register_push_token(p_token text, p_platform text, p_user_agent text default null)
returns void language plpgsql security definer set search_path = public as $$
declare v_uid uuid := auth.uid();
begin
  if v_uid is null then raise exception 'NOT_AUTHENTICATED'; end if;
  if p_platform not in ('android', 'ios', 'web') then raise exception 'INVALID_PLATFORM'; end if;
  if p_token is null or length(p_token) not between 20 and 4096 then raise exception 'INVALID_TOKEN'; end if;
  -- الجهاز نفسه قد ينتقل لمستخدم آخر (جهاز مشترك): الرمز يتبع آخر من سجّل الدخول عليه
  insert into public.push_tokens (token, user_id, platform, user_agent)
  values (p_token, v_uid, p_platform, left(p_user_agent, 300))
  on conflict (token) do update set user_id = excluded.user_id, platform = excluded.platform,
    user_agent = excluded.user_agent, last_seen_at = now();
  -- حد أقصى 15 جهازاً لكل مستخدم (يُحذف الأقدم)
  delete from public.push_tokens where token in (
    select token from public.push_tokens where user_id = v_uid order by last_seen_at desc offset 15);
end $$;

create or replace function public.fn_unregister_push_token(p_token text)
returns void language sql security definer set search_path = public as $$
  delete from public.push_tokens where token = p_token and user_id = auth.uid()
$$;

revoke all on function public.fn_register_push_token(text, text, text) from public, anon;
revoke all on function public.fn_unregister_push_token(text) from public, anon;
grant execute on function public.fn_register_push_token(text, text, text) to authenticated;
grant execute on function public.fn_unregister_push_token(text) to authenticated;

-- ─── من يصله الإشعار: مطابق لسياسة القراءة على notifications ───
create or replace function public.internal_push_targets(p_notification uuid)
returns table (token text, platform text)
language sql stable security definer set search_path = public as $$
  select t.token, t.platform
  from public.notifications n
  join public.profiles p on p.is_active
  join public.roles r on r.id = p.role_id
  join public.push_tokens t on t.user_id = p.id
  where n.id = p_notification
    and (
      -- لمستخدم بعينه
      (n.user_id is not null and p.id = n.user_id)
      -- لدور: في كل الفروع، أو فرع المستخدم، أو بوث تابع لفرعه، أو لمن يرى كل الفروع
      or (n.role_id is not null and p.role_id = n.role_id and (
            n.branch_id is null or p.branch_id = n.branch_id or r.all_branches or r.code = 'super_admin'
            or exists (select 1 from public.branches b where b.id = n.branch_id and b.is_kiosk and b.parent_branch_id = p.branch_id)))
      -- لكل من في فرع معيّن
      or (n.user_id is null and n.role_id is null and n.branch_id is not null and p.branch_id = n.branch_id)
    )
$$;
revoke all on function public.internal_push_targets(uuid) from public, anon, authenticated;
grant execute on function public.internal_push_targets(uuid) to service_role;

-- ─── تتبع الإرسال ───
alter table public.notifications add column if not exists pushed_at timestamptz;

-- ─── المحفّز: إشعار جديد ← دالة send-push ───
create or replace function public.trg_notifications_push()
returns trigger language plpgsql security definer set search_path = public, extensions as $$
begin
  -- لا يوقف أي خطأ هنا إنشاء الإشعار نفسه (الطلب غير متزامن عبر pg_net)
  begin
    perform net.http_post(
      url := 'https://lezzbokwhctkfmlanibf.supabase.co/functions/v1/send-push',
      body := jsonb_build_object('notification_id', new.id),
      headers := jsonb_build_object('Content-Type', 'application/json'),
      timeout_milliseconds := 8000);
  exception when others then
    raise warning 'push dispatch failed: %', sqlerrm;
  end;
  return new;
end $$;
revoke all on function public.trg_notifications_push() from public, anon, authenticated;

drop trigger if exists push_dispatch on public.notifications;
create trigger push_dispatch after insert on public.notifications
  for each row execute function public.trg_notifications_push();
