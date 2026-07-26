#!/usr/bin/env bash
set -euo pipefail

# Injected by Terraform via metadata_startup_script.
# Triggers on first boot and every subsequent start.

REPO_URL="${repo_url}"
CHANNELS="${channels}"
APP_DIR="/opt/tradingtv"
ENV_FILE_CONTENT='${production_env}'

logger -t tradingtv-tf "[1/5] Ensuring docker + git installed"
export DEBIAN_FRONTEND=noninteractive
apt-get update -y >/dev/null
apt-get install -y --no-install-recommends git docker.io docker-compose-plugin curl ca-certificates gnupg >/dev/null 2>&1 || true
systemctl enable --now docker 2>/dev/null || true

logger -t tradingtv-tf "[2/5] Cloning/updating $REPO_URL to $APP_DIR"
if [ ! -d "$APP_DIR/.git" ]; then
  git clone --depth 1 "$REPO_URL" "$APP_DIR"
else
  cd "$APP_DIR"
  git fetch --depth 1 origin main
  git reset --hard origin/main
fi

if [ -n "$ENV_FILE_CONTENT" ]; then
  logger -t tradingtv-tf "[3/5] Writing .env from TF var"
  printf '%s\n' "$ENV_FILE_CONTENT" > "$APP_DIR/.env"
  chmod 600 "$APP_DIR/.env"
  chown root:root "$APP_DIR/.env"
else
  logger -t tradingtv-tf "[3/5] No TF env injected; using .env.example if .env missing"
  [ -f "$APP_DIR/.env" ] || cp "$APP_DIR/.env.example" "$APP_DIR/.env"
fi

logger -t tradingtv-tf "[4/5] Running install.sh + setup.sh (channels=$CHANNELS)"
[ -f /etc/tradingtv.installed ] || (bash "$APP_DIR/google/install.sh" && touch /etc/tradingtv.installed)
bash "$APP_DIR/google/setup.sh" $CHANNELS

logger -t tradingtv-tf "[5/5] Starting channel services"
for ch in $CHANNELS; do
  systemctl enable "tradingtv-${ch}.service" || true
  systemctl restart "tradingtv-${ch}.service" || true
done

logger -t tradingtv-tf "Startup complete. health: http://127.0.0.1:8000/api/health"
