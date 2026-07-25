#!/usr/bin/env bash
set -euo pipefail

# =============================================================================
# TradingTV Setup - run after install.sh & after copying repo to /opt/tradingtv
#
#   Usage: ./setup.sh gold          # deploy the gold channel
#          ./setup.sh gold nasdaq   # deploy multiple channels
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
find "$APP_DIR/oracle" -name "*.sh" -exec chmod +x {} \;
find "$APP_DIR/scripts" -name "*.sh" -exec chmod +x {} \; 2>/dev/null || true

echo "[2/6] Ensuring environment file exists..."
if [ ! -f .env ]; then
  cp .env.example .env
  echo "NOTICE: Created default .env. Edit with your API keys before start!"
fi

echo "[3/6] Installing systemd service units..."
UNIT_DIR="/etc/systemd/system"
cp "$APP_DIR/oracle/systemd/tradingtv.target" "$UNIT_DIR/" 2>/dev/null || true
for ch in "${CHANNELS[@]}"; do
  sed -e "s/__CHANNEL__/$ch/g" "$APP_DIR/oracle/systemd/tradingtv@.service" \
    > "$UNIT_DIR/tradingtv-${ch}.service"
  systemctl enable "tradingtv-${ch}.service" || true
done
systemctl daemon-reload

echo "[4/6] Configuring firewall (UFW)..."
bash "$APP_DIR/oracle/firewall.sh"

echo "[5/6] Installing nginx vhost..."
bash "$APP_DIR/oracle/nginx.sh"

echo "[6/6] Pre-pulling Docker images..."
docker compose pull --quiet || true

echo "============================================================"
echo " Setup complete for channels: ${CHANNELS[*]}"
echo ""
echo " Next steps:"
echo "   1) Edit $APP_DIR/.env and set your keys"
echo "   2) Start:  sudo systemctl start tradingtv-gold"
echo "   3) Status: sudo systemctl status tradingtv-gold"
echo "   4) Logs:   journalctl -u tradingtv-gold -f"
echo "============================================================"
