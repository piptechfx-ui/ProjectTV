#!/usr/bin/env bash
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
  echo "ERROR: Run as root (sudo $0)"
  exit 1
fi

ufw --force reset
ufw default deny incoming
ufw default allow outgoing

ufw allow 22/tcp comment "SSH"
ufw allow 80/tcp comment "HTTP"
ufw allow 443/tcp comment "HTTPS"
ufw limit 22/tcp comment "SSH rate limit"

# Optional: expose backend / debug ports to specific IPs only
# ufw allow from YOUR_IP to any port 8000 proto tcp

ufw --force enable

echo "UFW status:"
ufw status verbose
