#!/usr/bin/env bash
# يُنفَّذ مرة واحدة بعد تجهيز السيرفر (سكربت Post-install في Hostinger). لا أسرار فيه.
export HOME=/root DEBIAN_FRONTEND=noninteractive
echo 'DPkg::Lock::Timeout "900";' > /etc/apt/apt.conf.d/99lock-timeout
mkdir -p /srv/hashem/public/hashem
command -v git >/dev/null && command -v jq >/dev/null || { apt-get update -qq; apt-get install -y -qq git jq curl ca-certificates; }
# صفحة حالة مؤقتة على المنفذ 80 حتى يعمل Supabase
ln -sfn /srv/hashem/public/status.json /srv/hashem/public/hashem/status.json
systemd-run --unit=hashem-preinstall --collect python3 -m http.server 80 --directory /srv/hashem/public
for i in 1 2 3 4 5; do
  [ -d /opt/hashem-src/.git ] || git clone -q --depth 1 --branch hostinger-trial https://github.com/abood12345615hb-sys/hashem /opt/hashem-src && break
  sleep 15
done
cat > /etc/systemd/system/hashem-agent.service <<'U'
[Unit]
Description=Hashim ERP trial: pull and apply the hostinger-trial branch
After=network-online.target docker.service
Wants=network-online.target
[Service]
Type=oneshot
Environment=HOME=/root
ExecStart=/bin/bash /opt/hashem-src/deploy/hostinger/agent.sh
TimeoutStartSec=3600
U
cat > /etc/systemd/system/hashem-agent.timer <<'U'
[Unit]
Description=Hashim ERP trial agent every 2 minutes
[Timer]
OnBootSec=1min
OnUnitInactiveSec=2min
[Install]
WantedBy=timers.target
U
systemctl daemon-reload
systemctl enable --now hashem-agent.timer
systemctl start --no-block hashem-agent.service
echo "post-install done"
