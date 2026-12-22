#!/usr/bin/env bash
# Pulls the latest sanitized configuration snapshot from pihub (no secrets/DBs).
set -euo pipefail

HOST="${PIHUB_HOST:-palzap@192.168.1.10}"
REPO="$(cd "$(dirname "$0")/.." && pwd)"

echo "Syncing sanitized configs from $HOST -> $REPO"

scp -q "$HOST:~/dockge/compose.yaml" "$REPO/docker/dockge/compose.yaml"
scp -q "$HOST:~/docker/pihole/compose.yaml" "$REPO/docker/pihole/compose.yaml"
scp -q "$HOST:~/docker/jellyfin/compose.yaml" "$REPO/docker/jellyfin/compose.yaml"
scp -q "$HOST:~/docker/navidrome/compose.yaml" "$REPO/docker/navidrome/compose.yaml"
scp -q "$HOST:~/docker/arr/compose.yaml" "$REPO/docker/arr/compose.yaml"
scp -q "$HOST:~/docker/arr/recyclarr/recyclarr.yml" "$REPO/docker/arr/recyclarr/recyclarr.yml"
scp -q "$HOST:~/docker/arr/sonarr/scripts/fix-ptbr.sh" "$REPO/docker/arr/scripts/fix-ptbr.sh"
scp -q "$HOST:~/docker/homepage/compose.yaml" "$REPO/docker/homepage/compose.yaml"
for f in settings.yaml widgets.yaml services.yaml docker.yaml bookmarks.yaml custom.css; do
  scp -q "$HOST:~/docker/homepage/config/$f" "$REPO/docker/homepage/config/$f" 2>/dev/null || true
done
scp -q "$HOST:~/docker/ps5upload/compose.yaml" "$REPO/docker/ps5upload/compose.yaml"
mkdir -p "$REPO/docker/stirling-pdf" "$REPO/docker/caddy"
scp -q "$HOST:~/docker/stirling-pdf/compose.yaml" "$REPO/docker/stirling-pdf/compose.yaml"
scp -q "$HOST:~/docker/caddy/compose.yaml" "$REPO/docker/caddy/compose.yaml"
scp -q "$HOST:~/docker/caddy/Caddyfile" "$REPO/docker/caddy/Caddyfile"
scp -q "$HOST:~/docker/homeassistant/compose.yaml" "$REPO/docker/homeassistant/compose.yaml"
for f in configuration.yaml automations.yaml scripts.yaml scenes.yaml; do
  scp -q "$HOST:~/docker/homeassistant/config/$f" "$REPO/docker/homeassistant/config/$f" 2>/dev/null || true
done

scp -q "$HOST:~/.bash_profile" "$REPO/retro/bash_profile"
scp -q "$HOST:~/.retroarch-launch.sh" "$REPO/retro/retroarch-launch.sh"
for f in retro-idle retro-web retro-update rom2chd esde-fixup.py; do
  scp -q "$HOST:~/bin/$f" "$REPO/retro/bin/$f"
done
scp -q "$HOST:~/.config/systemd/user/retro-idle.service" "$REPO/retro/systemd-user/retro-idle.service"
scp -q "$HOST:~/.config/systemd/user/retro-web.service" "$REPO/retro/systemd-user/retro-web.service"
scp -q "$HOST:~/ES-DE/settings/es_settings.xml" "$REPO/retro/es-de/es_settings.xml"
scp -q "$HOST:~/ES-DE/custom_systems/es_systems.xml" "$REPO/retro/es-de/custom_systems/es_systems.xml"
scp -q "$HOST:~/.config/retroarch/retroarch.cfg" "$REPO/retro/retroarch/retroarch.cfg"

rm -rf "$REPO/retro/retroarch/config"
mkdir -p "$REPO/retro/retroarch/config"
ssh -o BatchMode=yes "$HOST" 'cd ~/.config/retroarch/config && find . -maxdepth 2 \( -name "*.cfg" -o -name "*.opt" -o -name "*.slangp" \) -print0 | tar --null -T - -cf -' | tar xf - -C "$REPO/retro/retroarch/config"

ssh -o BatchMode=yes "$HOST" 'crontab -l' > "$REPO/system/crontab.palzap"
ssh -o BatchMode=yes "$HOST" 'cat /etc/fstab' > "$REPO/system/fstab"
ssh -o BatchMode=yes "$HOST" 'cat /etc/smartd.conf' > "$REPO/system/smartd.conf"
ssh -o BatchMode=yes "$HOST" 'cat /etc/systemd/system/getty@tty1.service.d/autologin.conf' > "$REPO/system/getty-tty1-autologin.conf"
ssh -o BatchMode=yes "$HOST" 'cat /boot/firmware/cmdline.txt' > "$REPO/system/cmdline.txt"
ssh -o BatchMode=yes "$HOST" 'grep -A15 "^\[games\]" /etc/samba/smb.conf' > "$REPO/system/smb.conf.games"
ssh -o BatchMode=yes "$HOST" 'grep -A8 "^\[ps5\]" /etc/samba/smb.conf' > "$REPO/system/smb.conf.ps5"

# Regenerate redacted templates
ssh -o BatchMode=yes "$HOST" 'sed -E "s/^([^#=]+)=.*/\1=CHANGE_ME/" ~/docker/pihole/.env' > "$REPO/docker/pihole/.env.example"
ssh -o BatchMode=yes "$HOST" 'sed -E "s/^([^#=]+)=.*/\1=CHANGE_ME/" ~/docker/caddy/.env' > "$REPO/docker/caddy/.env.example"
ssh -o BatchMode=yes "$HOST" 'sed -E "s/^([^#=]+)=.*/\1=CHANGE_ME/" ~/docker/arr/.env' > "$REPO/docker/arr/.env.example"
ssh -o BatchMode=yes "$HOST" 'sed -E "s/^([^#=]+)=.*/\1=CHANGE_ME/" ~/docker/homepage/.env' > "$REPO/docker/homepage/.env.example"
ssh -o BatchMode=yes "$HOST" 'sed -E "s/^([^:#]+):.*/\1: CHANGE_ME/" ~/docker/arr/recyclarr/secrets.yml' > "$REPO/docker/arr/recyclarr/secrets.yml.example"
ssh -o BatchMode=yes "$HOST" 'sed -E "s/^(api_key\s*=).*/\1 CHANGE_ME/" ~/docker/arr/soularr/config.ini' > "$REPO/docker/arr/soularr/config.ini.example"
ssh -o BatchMode=yes "$HOST" 'sed -E "s/(password:|key:).*/\1 CHANGE_ME/" ~/docker/arr/slskd/slskd.yml' > "$REPO/docker/arr/slskd/slskd.yml.example"
ssh -o BatchMode=yes "$HOST" 'sed -E "s/^(userCreds=).*/\1\"CHANGE_ME:CHANGE_ME\"/" ~/.skyscraper/config.ini' > "$REPO/retro/skyscraper/config.ini.example"

echo "Done. Review changes with: git status && git diff"
