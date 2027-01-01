#!/usr/bin/env bash
# يطبّق الإعدادات والدوال وملفات قاعدة البيانات الموجودة في هذا الفرع. آمن للتكرار.
set -Eeuo pipefail
. "$(dirname "$0")/lib.sh"
STEP=start
trap 'status "deploy:$STEP" error "line $LINENO"' ERR
fail() { status "deploy:$STEP" error "$1"; exit 1; }

STEP=config; status "deploy:$STEP" running
env_set SUPABASE_PUBLIC_URL "https://$API_HOST"
env_set API_EXTERNAL_URL "https://$API_HOST/auth/v1"
env_set PROXY_DOMAIN "$API_HOST"
env_set SITE_URL "$SITE_URL"
env_set ADDITIONAL_REDIRECT_URLS "$SITE_URL/**"
env_set ALLOWED_ORIGINS "$ALLOWED_ORIGINS"
env_set DISABLE_SIGNUP true
env_set ENABLE_EMAIL_AUTOCONFIRM false
env_set STUDIO_DEFAULT_ORGANIZATION "Hashim"
env_set STUDIO_DEFAULT_PROJECT "Hashim ERP"
env_set OPENAI_API_KEY ""
env_set COMPOSE_FILE "docker-compose.yml:docker-compose.caddy.yml:docker-compose.hashem.yml${EXTRA_COMPOSE:-}"
cp "$HERE/docker-compose.hashem.yml" "$SB/docker-compose.hashem.yml"
cp "$HERE/Caddyfile" "$SB/volumes/proxy/caddy/Caddyfile"
for f in manage-user send-push; do
  mkdir -p "$SB/volumes/functions/$f"; cp "$SRC/supabase/functions/$f/index.ts" "$SB/volumes/functions/$f/index.ts"
done
rm -rf "$SB/volumes/functions/hello"

STEP=containers; status "deploy:$STEP" running
systemctl stop hashem-preinstall 2>/dev/null || true   # صفحة الحالة المؤقتة على المنفذ 80
cd "$SB"
out=$(docker compose up -d --remove-orphans 2>&1) || printf '%s\n' "$out"
# الخدمات الأساسية يجب أن تعمل؛ تعطل خدمة ثانوية يظهر في الحالة ولا يوقف التجهيز
healthy() { [ "$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' "$1" 2>/dev/null)" = healthy ]; }
for i in $(seq 1 120); do
  miss=""; for c in supabase-db supabase-auth supabase-rest supabase-storage supabase-envoy; do healthy $c || miss="$miss $c"; done
  [ -z "$miss" ] && break
  sleep 5
done
[ -z "$miss" ] || fail "not healthy:$miss | $(printf '%s' "$out" | tail -n 5 | cut -c1-300)"
docker compose up -d --remove-orphans >/dev/null 2>&1 || true

docker exec -e PROXY_DOMAIN="$API_HOST" supabase-caddy caddy reload --config /etc/caddy/Caddyfile --adapter caddyfile >/dev/null 2>&1 || docker compose restart caddy >/dev/null 2>&1

STEP=database; status "deploy:$STEP" running
if [ "$(sql postgres -Atc "select to_regclass('public.profiles') is not null")" != t ]; then
  # as: 00 و01 و03 بدور postgres (مالك الجداول)، والبيانات المرجعية بدور يستطيع تأجيل المشغلات
  out=$( { echo 'begin;'; cat "$HERE/db/00_extensions.sql" "$HERE/db/01_schema.sql"; echo 'commit;'; } | sql postgres 2>&1 >/dev/null) || fail "schema: $(printf '%s' "$out" | grep -v NOTICE | tail -n 6 | cut -c1-300)"
  out=$( { echo "begin; set local session_replication_role = replica;"; cat "$HERE/db/02_seed.sql"; echo 'commit;'; } | sql supabase_admin 2>&1 >/dev/null) || fail "seed: $(printf '%s' "$out" | tail -n 6 | cut -c1-300)"
fi
if [ "$(sql postgres -Atc "select count(*) from storage.buckets where id = 'product-images'")" = 0 ]; then
  out=$( { echo 'begin; set local search_path = public, extensions;'; cat "$HERE/db/03_platform.sql"; echo 'commit;'; } | sql postgres 2>&1 >/dev/null) || fail "platform: $(printf '%s' "$out" | tail -n 6 | cut -c1-300)"
fi

STEP=migrations; status "deploy:$STEP" running
sql supabase_admin -c "create schema if not exists hashem_deploy; create table if not exists hashem_deploy.migrations(version text primary key, applied_at timestamptz not null default now());" 2>/dev/null
BASE=$(cat "$HERE/db/baseline")
for f in $(ls "$SRC"/supabase/migrations/*.sql | sort); do
  v=$(basename "$f" .sql)
  [[ "$v" > "$BASE" ]] || continue
  [ "$(sql supabase_admin -Atc "select count(*) from hashem_deploy.migrations where version = '$v'")" = 0 ] || continue
  out=$( { echo 'begin; set local search_path = public, extensions;'; cat "$f"; echo; echo 'commit;'; } | sql postgres 2>&1 >/dev/null) || fail "$v: $(printf '%s' "$out" | tail -n 6 | cut -c1-300)"
  sql supabase_admin -c "insert into hashem_deploy.migrations(version) values ('$v')"
done
sql postgres -c "notify pgrst, 'reload schema'"
# إشعار المستخدمين بالإصدارات الجديدة للتطبيقات (إعادة الجدولة بنفس الاسم تحدّثها ولا تكررها)
sql postgres -Atc "select cron.schedule('app_release_poll', '*/10 * * * *', 'select public.fn_app_release_poll();')" >/dev/null

STEP=functions; status "deploy:$STEP" running
h=$(cat "$SB"/volumes/functions/{manage-user,send-push}/index.ts | sha256sum | cut -c1-16)
if [ "$(cat "$SB/.functions-hash" 2>/dev/null)" != "$h" ]; then docker compose restart functions >/dev/null 2>&1; echo "$h" > "$SB/.functions-hash"; fi

git -C "$SRC" rev-parse HEAD > "$SB/.deployed"
# بيانات دخول لوحة Studio لصاحب السيرفر فقط
( umask 077; printf 'https://%s\nuser: %s\npassword: %s\n' "$API_HOST" "$(env_get DASHBOARD_USERNAME)" "$(env_get DASHBOARD_PASSWORD)" > /root/supabase-studio.txt )
status "deploy:done" ok "$(sql postgres -Atc "select 'tables='||(select count(*) from pg_class where relnamespace='public'::regnamespace and relkind='r')||' functions='||(select count(*) from pg_proc where pronamespace='public'::regnamespace)||' policies='||(select count(*) from pg_policies)||' users='||(select count(*) from auth.users)||' business_data='||(case when exists(select 1 from sales_invoices) or exists(select 1 from purchase_invoices) or exists(select 1 from products) or exists(select 1 from customers) or exists(select 1 from journal_entries) then 'present' else 'none' end)")"
