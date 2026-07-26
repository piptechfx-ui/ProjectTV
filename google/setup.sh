#!/usr/bin/env bash
set -euo pipefail

# =============================================================================
# TradingTV GCP Setup - run after google/install.sh and after copying the repo
# to /opt/tradingtv.
#
#   Usage: sudo bash google/setup.sh gold           # single channel
#          sudo bash google/setup.sh gold nasdaq    # multiple channels
# =============================================================================

APP_DIR="/opt/tradingtv"
CHANNELS=("${@:-gold}")
cd "$APP_DIR"

if [ ! -f docker-compose.yml ]; then
  echo "ERROR: docker-compose.yml not found in $APP_DIR"
  exit 1
fi

echo "[1/6] Setting file permissions..."
find "$APP_DIR/stream" -name "*.sh" -exec chmod +x {} \;
find "$APP_DIR/google" -name "*.sh" -exec chmod +x {} \;
find "$APP_DIR/scripts" -name "*.sh" -exec chmod +x {} \; 2>/dev/null || true

echo "[2/6] Ensuring environment file exists..."
if [ ! -f .env ]; then
  cp .env.example .env
  echo "NOTICE: Created default .env — edit with your keys before starting services!"
fi

echo "[3/6] Installing systemd channel services..."
UNIT_DIR="/etc/systemd/system"
cp "$APP_DIR/google/systemd/tradingtv.target" "$UNIT_DIR/" 2>/dev/null || true
for ch in "${CHANNELS[@]}"; do
  sed -e "s/__CHANNEL__/$ch/g" "$APP_DIR/google/systemd/tradingtv@.service" \
    > "$UNIT_DIR/tradingtv-${ch}.service"
  systemctl enable "tradingtv-${ch}.service" || true
done
systemctl daemon-reload

echo "[4/6] Configuring GCP-compatible firewall (UFW on-host)..."
bash "$APP_DIR/google/firewall.sh"

echo "[5/6] Installing Nginx vhost (HTTP + optional Let's Encrypt)..."
bash "$APP_DIR/google/nginx.sh"

echo "[6/6] Pre-pulling Docker images..."
docker compose pull --quiet || true

echo "============================================================"
echo " Setup complete for channels: ${CHANNELS[*]}"
echo ""
echo " Next steps:"
echo "   1) sudo -u tradingtv nano $APP_DIR/.env       # set keys"
echo "   2) sudo systemctl start tradingtv-gold"
echo "   3) sudo systemctl status tradingtv-gold -l     # verify"
echo "   4) journalctl -u tradingtv-gold -f             # watch live logs"
echo "============================================================"
