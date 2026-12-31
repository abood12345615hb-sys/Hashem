#!/usr/bin/env bash
# يعمل كل دقيقتين: يسحب فرع hostinger-trial، ويثبّت أو يطبّق الجديد فقط.
set -uo pipefail
exec 9>/run/hashem-agent.lock; flock -n 9 || exit 0
SRC=${SRC:-/opt/hashem-src}; SB=${SB:-/opt/supabase}
git -C "$SRC" fetch -q --depth 1 origin hostinger-trial && git -C "$SRC" reset -q --hard FETCH_HEAD
rev=$(git -C "$SRC" rev-parse HEAD)
[ "$(cat "$SB/.deployed" 2>/dev/null)" = "$rev" ] && exit 0
# محاولة فاشلة لا تُكرَّر على نفس الإصدار أكثر من 3 مرات
t=/run/hashem-tries-$rev; n=$(cat "$t" 2>/dev/null || echo 0); [ "$n" -ge 3 ] && exit 0; echo $((n+1)) > "$t"
D="$SRC/deploy/hostinger"
{ echo "=== $(date -u +%FT%TZ) $rev try $((n+1))"; bash "$D/install.sh" && bash "$D/deploy.sh"; echo "rc=$?"; } >> /var/log/hashem-deploy.log 2>&1
