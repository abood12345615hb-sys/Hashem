#!/usr/bin/env bash
# يثبّت Supabase على السيرفر مرة واحدة. كل الأسرار تُولَّد على السيرفر ولا تغادره.
set -Eeuo pipefail
umask 022
. "$(dirname "$0")/lib.sh"
STEP=start
trap 'status "install:$STEP" error "line $LINENO"' ERR

STEP=packages; status "install:$STEP" running
export DEBIAN_FRONTEND=noninteractive
if [ "${SKIP_OS:-0}" = 0 ] && [ ! -f /var/lib/hashem-os-ready ]; then  # مرة واحدة فقط
  echo 'DPkg::Lock::Timeout "900";' > /etc/apt/apt.conf.d/99lock-timeout
  apt-get update -qq
  apt-get install -y -qq git jq openssl curl ca-certificates fail2ban unattended-upgrades ufw
  systemctl enable --now fail2ban || true
  ufw allow 22/tcp >/dev/null; ufw allow 80/tcp >/dev/null; ufw allow 443 >/dev/null; ufw --force enable >/dev/null || true
  if [ ! -f /swapfile ] && [ "$(swapon --noheadings | wc -l)" = 0 ]; then
    fallocate -l 4G /swapfile && chmod 600 /swapfile && mkswap /swapfile >/dev/null && swapon /swapfile
    echo '/swapfile none swap sw 0 0' >> /etc/fstab
    echo 'vm.swappiness=10' > /etc/sysctl.d/99-hashem.conf; sysctl -q --system || true
  fi
  touch /var/lib/hashem-os-ready
fi

if [ ! -f "$SB/.installed" ]; then
  STEP=download; status "install:$STEP" running
  if [ ! -f "$SB/.env" ]; then
    rm -rf "$SB"; tmp=$(mktemp -d)
    git -c advice.detachedHead=false clone --quiet --depth 1 --filter=blob:none --sparse --branch "$SUPABASE_REF" https://github.com/supabase/supabase "$tmp/s"
    git -C "$tmp/s" sparse-checkout set docker
    # يطبع هذا السكربت المفاتيح التي يولّدها، فلا نحفظ مخرجاته
    ( cd "$(dirname "$SB")" && sh "$tmp/s/docker/setup.sh" --yes --ref "$SUPABASE_REF" --project-dir "$(basename "$SB")" $([ "${SKIP_OS:-0}" = 1 ] && echo --skip-deps) > /dev/null 2> "$tmp/err" ) \
      || { status "install:$STEP" error "$(tail -c 400 "$tmp/err")"; rm -rf "$SB"; exit 1; }
    rm -rf "$tmp" "$SB/.env.old"
  fi
  chmod 700 "$SB"; chmod 600 "$SB/.env"
  touch "$SB/.installed"
fi
status "install:done" ok
