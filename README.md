# pihub — Raspberry Pi 5 (16 GB) Home Server & Retro Console

Infrastructure-as-code snapshot of **`pihub`** (`192.168.1.10`, Tailscale `100.64.109.88`), running **Debian 13 (Trixie) 64-bit** on a **Raspberry Pi 5 (16 GB)** booted from a **1 TB Samsung 860 QVO** USB 3.0 SSD.

> **Security:** All `.env`, `secrets.yml`, API keys, passwords, and databases are excluded from Git. Use the `*.example` templates when restoring from scratch.

---

## Architecture Overview

### Storage Split
* **1 TB Samsung 860 QVO SSD (`/`):** OS, Docker stacks/configs/databases (`~/docker`), and the curated **Retro Console** library (`~/games`, shared via `smb://pihub.local/games`).
* **4 TB WD Red Plus CMR (`/mnt/storage`, `LABEL=storage`, `WDC WD40EFZZ`):** Mounted via `/etc/fstab` over USB 3.0 UAS — stores Movies, TV, Music, Usenet/Torrent downloads & seeding, PS5 packages (`/mnt/storage/data/torrents/ps5`, shared read-only via `smb://pihub.local/ps5`), and nightly retro save backups (`/mnt/storage/backups/retro-saves`).

### Docker Stacks (`docker/`)
| Stack | Services | Ports / Notes |
|---|---|---|
| `dockge` | Dockge | `https://dockge.palzap.dev` (`:5001`) — Web UI managing `~/docker/*` |
| `caddy` | Caddy (`caddy-cloudflare`) | `:80`/`:443` — Reverse proxy + auto Let's Encrypt wildcard TLS (`palzap.dev`, `*.palzap.dev`) via Cloudflare DNS-01 |
| `pihole` | Pi-hole v6 + Unbound (`klutchell/unbound`) | `https://pihole.palzap.dev` (`:8081/admin`), DNS `:53` → Unbound `127.0.0.1#5335` (recursive DNSSEC) + local wildcard `*.palzap.dev → 192.168.1.10` |
| `jellyfin` | Jellyfin | `https://jellyfin.palzap.dev` (`:8096`, host network, Direct Play for Xiaomi TV Box S 3rd Gen + LG B4) |
| `navidrome` | Navidrome | `https://music.palzap.dev` (`:4533`) — Subsonic music streaming |
| `arr` | **Core:** Sonarr (`sonarr.palzap.dev`), Radarr (`radarr.palzap.dev`), Bazarr (`bazarr.palzap.dev`), Prowlarr (`prowlarr.palzap.dev`), SABnzbd (`sab.palzap.dev`), qBittorrent (`qbit.palzap.dev`), Seerr (`seerr.palzap.dev`), Unpackerr, Recyclarr v8<br>**`profiles: [music]`:** Lidarr (`lidarr.palzap.dev`, `flac2mp3` V0), Gluetun (PrivadoVPN NL), slskd (`slskd.palzap.dev`), Soularr | Single `/mnt/storage/data` mount for atomic moves & hardlinks; `4K + fallback` and `1080p` TRaSH WEB profiles synced daily by Recyclarr; `fix-ptbr.sh` relabels embedded pt-BR tracks on import |
| `ps5upload` | `ps5upload-engine-webui` | `https://ps5.palzap.dev` (`:19113`/`19114`), `PS5_ADDR=192.168.1.11`, mounts `/mnt/storage/data/torrents/ps5:/pkgs:ro` |
| `stirling-pdf` | Stirling-PDF | `https://pdf.palzap.dev` (`:8082`) — Private local PDF toolbox & OCR (`en_GB`, `pt_PT`) |
| `homeassistant` | Home Assistant Container (+ HACS & Tuya Local) | `https://ha.palzap.dev` (`:8123`, host network, no `/run/dbus` so Pi Bluetooth stays dedicated to DualSense), local control of Baxi ACs & hot water heat pump + actionable away AC alert |
| `homepage` | Homepage | `https://palzap.dev` / `https://home.palzap.dev` (`:3000`) — Restrained dark Operate-mode dashboard with live widgets, full-card links, and inline Retro Console toggle (`https://retro.palzap.dev`) |

### Retro Console (`retro/`)
* Auto-logs in `palzap` on `tty1` → `~/.bash_profile` → `~/.retroarch-launch.sh` → `cage` Wayland kiosk (1080p@60) → **ES-DE** + **RetroArch 1.20** (`vulkan` video + native `pipewire` audio, `gl` per-core override for Mupen64Plus-Next/GLideN64).
* Default cores: **SwanStation** (PS1, 3× scale + PGXP, `psone-*` BIOSes), **melonDS DS** (NDS), **Mupen64Plus-Next** (N64), **Nestopia**, **Snes9x**, **Genesis Plus GX**, **Gambatte**, **mGBA**, **Flycast**, **PPSSPP**.
* 1-frame Run-Ahead + Slang shaders (`zfast-crt.slangp` for 8/16-bit consoles, `lcd3x.slangp` for handhelds).
* Background daemons managed by `systemd --user`: `retro-idle.service` (30-min idle shutdown + Bluetooth DualSense disconnect) and `retro-web.service` (`:8099`, inline Homepage toggle).
* Cron: `*/10 * * * * ~/bin/retro-update` (auto `rom2chd` `.chd`/`.m3u` conversion + Skyscraper scraping + ES-DE refresh) and daily `04:30` save backup to `/mnt/storage/backups/retro-saves/`.

---

## 4 TB WD Red Plus (CMR) Cutover Checklist

When the new 4 TB WD Red Plus arrives:

1. **Test SMART health:**
   ```bash
   lsblk -o NAME,SIZE,MODEL,SERIAL,TRAN
   sudo smartctl -d sat -H -A /dev/sdX
   sudo smartctl -d sat -t short /dev/sdX
   ```
2. **Format ext4 with label `storage`:**
   ```bash
   sudo wipefs -a /dev/sdX
   sudo parted /dev/sdX --script mklabel gpt mkpart storage ext4 0% 100%
   sudo mkfs.ext4 -L storage -m 1 -T largefile /dev/sdX1
   ```
3. **Replace the temporary SSD bind mount in `/etc/fstab`:**
   * Remove `/home/palzap/storage-temp /mnt/storage none bind,nofail 0 0`
   * Add: `LABEL=storage /mnt/storage ext4 defaults,noatime,nofail,x-systemd.device-timeout=30 0 2`
   * `sudo umount /mnt/storage && sudo systemctl daemon-reload && sudo mount -a`
4. **Create directory tree & permissions:**
   ```bash
   sudo mkdir -p /mnt/storage/data/{media/{movies,tv,music},usenet/{incomplete,complete/{tv,movies,music}},torrents/{incomplete,tv,movies,music,ps5},slskd/{incomplete,downloads},recycle/lidarr} /mnt/storage/{photos,share,backups/retro-saves}
   sudo chown -R palzap:palzap /mnt/storage
   ```
5. **Re-add `/mnt/storage` disk meter** in `~/docker/homepage/config/widgets.yaml` (`disk: [/, /mnt/storage]`).
6. **Start the stacks:**
   ```bash
   cd ~/docker/arr && docker compose --profile music up -d
   cd ~/docker/navidrome && docker compose up -d
   ```
7. **Remove temporary SSD folder:** `rm -rf ~/storage-temp`.

---

## Syncing Changes from `pihub`

Run `./scripts/sync-from-pi.sh` from this repo on your Mac to pull the latest sanitized configs from `palzap@192.168.1.10`, then `git diff` and commit.
