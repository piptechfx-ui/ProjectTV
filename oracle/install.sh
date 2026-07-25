#!/usr/bin/env bash
set -euo pipefail

# =============================================================================
# TradingTV - Oracle Cloud VM Provisioning (Ubuntu 24.04 LTS / ARM64 or x86)
#
# Run this script as root on a freshly provisioned Oracle VM:
#   sudo bash install.sh
# =============================================================================

LOG_FILE="/var/log/tradingtv-install.log"
exec > >(tee -a "$LOG_FILE") 2>&1

echo "============================================================"
echo " TradingTV Oracle Installer $(date -Iseconds)"
echo "============================================================"

if [ "$(id -u)" -ne 0 ]; then
  echo "ERROR: Run as root (sudo bash $0)"
  exit 1
fi

export DEBIAN_FRONTEND=noninteractive

echo "[1/7] Updating system packages..."
apt-get update -y
apt-get full-upgrade -y
apt-get install -y --no-install-recommends \
  ca-certificates curl gnupg lsb-release software-properties-common \
  ufw fail2ban unattended-upgrades apt-transport-https \
  htop vim tmux jq net-tools dnsutils git \
  supervisor xvfb pulseaudio ffmpeg fonts-liberation \
  python3 python3-pip python3-venv

echo "[2/7] Installing Docker + Docker Compose..."
curl -fsSL https://get.docker.com | sh
systemctl enable --now docker

ARCH=$(dpkg --print-architecture)
COMPOSE_VERSION=$(curl -s https://api.github.com/repos/docker/compose/releases/latest | jq -r .tag_name)
curl -SL "https://github.com/docker/compose/releases/download/${COMPOSE_VERSION}/docker-compose-linux-${ARCH}" \
  -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose
ln -sf /usr/local/bin/docker-compose /usr/bin/docker-compose || true
docker compose version

echo "[3/7] Installing Google Chrome..."
if ! command -v google-chrome >/dev/null 2>&1; then
  curl -fsSL https://dl.google.com/linux/linux_signing_key.pub | gpg --dearmor -o /usr/share/keyrings/googlechrome-linux-keyring.gpg
  echo "deb [arch=${ARCH} signed-by=/usr/share/keyrings/googlechrome-linux-keyring.gpg] https://dl.google.com/linux/chrome/deb/ stable main" \
    > /etc/apt/sources.list.d/google-chrome.list
  apt-get update -y
  apt-get install -y --no-install-recommends google-chrome-stable || {
    # fallback: install chromium if Chrome unavailable on this arch
    apt-get install -y --no-install-recommends chromium-browser
    ln -sf /usr/bin/chromium-browser /usr/bin/google-chrome || true
  }
fi

echo "[4/7] Installing Nginx..."
apt-get install -y --no-install-recommends nginx certbot python3-certbot-nginx
systemctl enable --now nginx

echo "[5/7] Creating TradingTV user and directories..."
id -u tradingtv >/dev/null 2>&1 || useradd -r -m -s /bin/bash -G docker,www-data tradingtv
mkdir -p /opt/tradingtv /var/log/tradingtv /var/lib/tradingtv
chown -R tradingtv:tradingtv /opt/tradingtv /var/log/tradingtv /var/lib/tradingtv
chmod 755 /opt/tradingtv

echo "[6/7] Tuning sysctl for 24/7 streaming stability..."
cat > /etc/sysctl.d/99-tradingtv.conf <<'EOF'
vm.swappiness = 10
vm.overcommit_memory = 1
net.core.somaxconn = 65535
net.ipv4.tcp_max_syn_backlog = 65535
net.ipv4.tcp_fin_timeout = 15
net.ipv4.tcp_keepalive_time = 300
fs.inotify.max_user_watches = 524288
fs.file-max = 2097152
EOF
sysctl --system >/dev/null

cat > /etc/security/limits.d/99-tradingtv.conf <<'EOF'
tradingtv soft nofile 65536
tradingtv hard nofile 65536
root soft nofile 65536
root hard nofile 65536
EOF

echo "[7/7] Enabling automatic security updates..."
dpkg-reconfigure -f noninteractive unattended-upgrades

echo "============================================================"
echo " Oracle base install complete."
echo " Logs: $LOG_FILE"
echo " Next: copy this project to /opt/tradingtv and run setup.sh"
echo "============================================================"
