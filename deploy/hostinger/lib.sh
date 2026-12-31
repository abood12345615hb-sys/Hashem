# دوال مشتركة
SRC=${SRC:-/opt/hashem-src}
SB=${SB:-/opt/supabase}
PUB=${PUB:-/srv/hashem/public}
HERE="$SRC/deploy/hostinger"
set -a; . "$HERE/config.env"; set +a
API_HOST=${API_HOST_OVERRIDE:-$API_HOST}
LOG=/var/log/hashem-deploy.log
mkdir -p "$PUB"

env_get() { grep "^$1=" "$SB/.env" | head -n1 | cut -d= -f2-; }
env_set() { # KEY VALUE
  if grep -q "^$1=" "$SB/.env"; then
    awk -v k="$1" -v v="$2" 'index($0, k"=")==1 { print k"="v; next } { print }' "$SB/.env" > "$SB/.env.tmp" && cat "$SB/.env.tmp" > "$SB/.env" && rm -f "$SB/.env.tmp"
  else echo "$1=$2" >> "$SB/.env"; fi
}
sql() { # role, ثم معاملات psql
  local role="$1"; shift
  docker exec -i -e PGPASSWORD="$(env_get POSTGRES_PASSWORD)" supabase-db psql -h localhost -U "$role" -d postgres -v ON_ERROR_STOP=1 -q "$@"
}
status() { # step state [detail]
  local anon="" users="" fns="" ct="[]"
  if [ -f "$SB/.env" ]; then anon=$(env_get ANON_KEY); [[ "$anon" == *your-* ]] && anon=""; fi
  ct=$(docker ps -a --format '{{.Names}}|{{.Status}}' 2>/dev/null | jq -R 'split("|")|{name:.[0],status:.[1]}' | jq -s . 2>/dev/null || echo '[]')
  jq -n --arg step "$1" --arg state "$2" --arg detail "${3:-}" --arg commit "$(git -C "$SRC" rev-parse --short HEAD 2>/dev/null)" \
     --arg at "$(date -u +%FT%TZ)" --arg anon "$anon" --argjson containers "${ct:-[]}" \
     '{step:$step,state:$state,detail:$detail,commit:$commit,at:$at,anon_key:$anon,containers:$containers}' > "$PUB/status.json.tmp" \
    && mv "$PUB/status.json.tmp" "$PUB/status.json"
}
