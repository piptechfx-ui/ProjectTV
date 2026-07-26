#!/usr/bin/env bash
set -euo pipefail

# =============================================================================
# Host-level UFW rules for a Google Cloud GCE VM.
#
# IMPORTANT — also configure the GCP VPC Firewall (Console → VPC Firewall):
#   - default-allow-ssh  : tcp:22    from IAP range OR your home IP only
#   - default-allow-http : tcp:80    from 0.0.0.0/0
#   - default-allow-https: tcp:443   from 0.0.0.0/0
# The Google-guest-agent default tags should handle this.
# =============================================================================

if [ "$(id -u)" -ne 0 ]; then
  echo "ERROR: Run as root (sudo $0)"
  exit 1
fi

ufw --force reset
ufw default deny incoming
ufw default allow outgoing

# Always allow loopback
ufw allow in on lo
ufw allow out on lo

# SSH (Google IAP recommended range 35.235.240.0/20 is safer than 0.0.0.0/0)
ufw allow from 35.235.240.0/20 to any port 22 proto tcp comment "GCP IAP SSH Tunnel"
ufw limit 22/tcp comment "SSH rate limit"

# HTTP / HTTPS (frontend + API + certbot ACME challenges)
ufw allow 80/tcp comment "HTTP (Nginx)"
ufw allow 443/tcp comment "HTTPS (Nginx)"

# Optional: expose Prometheus / node_exporter internally, or debug port 9222 for Chrome CDP
# ufw allow from 10.128.0.0/9 to any port 9090 proto tcp comment "VPC internal Prometheus"

# Allow Docker bridge (required for container ↔ host networking)
ufw allow in on docker0 from 172.16.0.0/12
ufw allow out on docker0

ufw --force enable

echo "=== UFW Rules ==="
ufw status verbose

echo ""
echo "REMINDER: Double-check the GCP VPC Firewall rules allow tcp/22, tcp/80, tcp/443 for the VM's network tag."
