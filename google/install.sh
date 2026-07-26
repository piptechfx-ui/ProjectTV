#!/usr/bin/env bash
set -euo pipefail

# =============================================================================
# TradingTV - Google Cloud GCE Provisioning (Ubuntu 24.04 LTS, x86_64 / ARM64)
#
# Assumes you already ran: apt update && apt upgrade -y && apt install -y git docker.io
# Run as root:
#   sudo bash google/install.sh
# =============================================================================

LOG_FILE="/var/log/tradingtv-install.log"
exec > >(tee -a "$LOG_FILE") 2>&1

echo "============================================================"
echo " TradingTV Google Cloud Installer $(date -Iseconds)"
echo "============================================================"

if [ "$(id -u)" -ne 0 ]; then
  echo "ERROR: Run as root (sudo bash $0)"
  exit 1
fi

export DEBIAN_FRONTEND=noninteractive

echo "[1/6] Updating packages and installing OS dependencies..."
apt-get update -y
apt-get install -y --no-install-recommends \
  ca-certificates curl gnupg lsb-release software-properties-common \
  ufw fail2ban unattended-upgrades apt-transport-https \
  htop vim tmux jq net-tools dnsutils \
  supervisor xvfb pulseaudio ffmpeg fonts-liberation fonts-noto-color-emoji \
  python3 python3-pip python3-venv \
  nginx certbot python3-certbot-nginx

# Ensure Docker group exists even if Docker was pre-installed via .deb
systemctl enable --now docker 2>/dev/null || true

# Docker Compose plugin if missing
if ! docker compose version >/dev/null 2>&1; then
  echo "[NOTE] Installing docker-compose-plugin..."
  apt-get install -y --no-install-recommends docker-compose-plugin 2>/dev/null || \
  curl -SL "https://github.com/docker/compose/releases/latest/download/docker-compose-linux-$(uname -m)" \
    -o /usr/local/lib/docker/cli-plugins/docker-compose
  chmod +x /usr/local/lib/docker/cli-plugins/docker-compose 2>/dev/null || true
fi
docker compose version

echo "[2/6] Installing Google Chrome for TradingView headless capture..."
ARCH=$(dpkg --print-architecture)
if ! command -v google-chrome >/dev/null 2>&1; then
  curl -fsSL https://dl.google.com/linux/linux_signing_key.pub | gpg --dearmor -o /usr/share/keyrings/googlechrome-linux-keyring.gpg 2>/dev/null || true
  echo "deb [arch=${ARCH} signed-by=/usr/share/keyrings/googlechrome-linux-keyring.gpg] https://dl.google.com/linux/chrome/deb/ stable main" \
    > /etc/apt/sources.list.d/google-chrome.list
  apt-get update -y
  apt-get install -y --no-install-recommends google-chrome-stable || {
    echo "Google Chrome repo not available on ${ARCH}. Falling back to Chromium."
    apt-get install -y --no-install-recommends chromium-browser
    ln -sf /usr/bin/chromium-browser /usr/bin/google-chrome || true
  }
fi
google-chrome --version || chromium-browser --version || true

echo "[3/6] Creating TradingTV user..."
id -u tradingtv >/dev/null 2>&1 || useradd -r -m -s /bin/bash -G docker,www-data tradingtv
mkdir -p /opt/tradingtv /var/log/tradingtv /var/lib/tradingtv
chown -R tradingtv:tradingtv /opt/tradingtv /var/log/tradingtv /var/lib/tradingtv
chmod 755 /opt/tradingtv

# Give docker socket group access
usermod -aG docker tradingtv 2>/dev/null || true

echo "[4/6] Tuning sysctl for 24/7 streaming..."
cat > /etc/sysctl.d/99-tradingtv.conf <<'EOF'
vm.swappiness = 10
vm.overcommit_memory = 1
net.core.somaxconn = 65535
net.ipv4.tcp_max_syn_backlog = 65535
net.ipv4.tcp_fin_timeout = 15
net.ipv4.tcp_keepalive_time = 300
net.ipv4.tcp_tw_reuse = 1
fs.inotify.max_user_watches = 524288
fs.file-max = 2097152
net.core.netdev_max_backlog = 5000
EOF
sysctl --system >/dev/null

cat > /etc/security/limits.d/99-tradingtv.conf <<'EOF'
tradingtv soft nofile 65536
tradingtv hard nofile 65536
root soft nofile 65536
root hard nofile 65536
EOF

echo "[5/6] GCP Guest Agent + serial console tuning..."
systemctl enable --now google-guest-agent 2>/dev/null || true
systemctl enable --now google-osconfig-agent 2>/dev/null || true

# Serial console: show boot logs for debugging streams
sed -i 's/^#GRUB_TERMINAL=.*/GRUB_TERMINAL=serial/' /etc/default/grub 2>/dev/null || true
sed -i 's|^GRUB_CMDLINE_LINUX_DEFAULT=.*|GRUB_CMDLINE_LINUX_DEFAULT="console=ttyS0,38400n8d"|' /etc/default/grub 2>/dev/null || true
update-grub 2>/dev/null || true

echo "[6/6] Enabling auto-upgrades + fail2ban..."
dpkg-reconfigure -f noninteractive unattended-upgrades || true
systemctl enable --now fail2ban 2>/dev/null || true
systemctl enable --now nginx 2>/dev/null || true

echo "============================================================"
echo " Google Cloud base install complete."
echo " Logs: $LOG_FILE"
echo " Next: clone/copy the repo to /opt/tradingtv then:"
echo "   sudo bash google/setup.sh gold nasdaq btc"
echo "============================================================"
