#!/usr/bin/env bash
set -euo pipefail

# Convenience deployment helper for CI or one-shot runs.
# Usage:
#   DOMAIN=tv.example.com CHANNELS="gold nasdaq" bash oracle/docker/deploy.sh
# Or:
#   ./deploy gold

APP_DIR="/opt/tradingtv"
CHANNELS=("${@:-gold}")

if [ ! -d "$APP_DIR" ]; then
  git clone https://github.com/your-user/ProjectTV "$APP_DIR"
fi

cd "$APP_DIR"
git pull --ff-only origin main

if [ ! -f .env ]; then
  cp .env.example .env
fi

bash oracle/setup.sh "${CHANNELS[@]}"

for ch in "${CHANNELS[@]}"; do
  systemctl restart "tradingtv-${ch}.service"
  systemctl status "tradingtv-${ch}.service" --no-pager -l || true
done

echo "Deployment finished at $(date)"
