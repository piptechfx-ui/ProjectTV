#!/usr/bin/env bash
set -euo pipefail

# =============================================================================
# Nginx vhost installer for Google Cloud GCE.
#
# Usage:
#   DOMAIN=tv.yourproject.com   bash google/nginx.sh       # with LE cert
#   (no DOMAIN)                  bash google/nginx.sh       # plain HTTP for testing
# =============================================================================

DOMAIN="${DOMAIN:-tradingtv.local}"
APP_DIR="${APP_DIR:-/opt/tradingtv}"
NGINX_DIR="/etc/nginx"

echo "Installing TradingTV Nginx vhost for: $DOMAIN"

mkdir -p "$NGINX_DIR/sites-available" "$NGINX_DIR/sites-enabled"

cat > "$NGINX_DIR/sites-available/tradingtv.conf" <<EOF
server {
    listen 80;
    listen [::]:80;
    server_name $DOMAIN;

    # Larger body size for TradingView webhooks w/ large JSON
    client_max_body_size 100M;
    client_body_timeout 60s;

    access_log /var/log/nginx/tradingtv-access.log;
    error_log  /var/log/nginx/tradingtv-error.log warn;

    # Real IP from GCP L7 LB / Cloud CDN / Cloud Armor
    set_real_ip_from 130.211.0.0/22;
    set_real_ip_from 35.191.0.0/16;
    set_real_ip_from 2001:db8::/32;
    real_ip_header X-Forwarded-For;
    real_ip_recursive on;

    # ACME challenges for Let's Encrypt (certbot webroot plugin)
    location /.well-known/acme-challenge/ {
        root /var/www/certbot;
        try_files \$uri =404;
    }

    # React dashboard (incl. WebSocket live-updates)
    location / {
        proxy_pass http://127.0.0.1:3000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_read_timeout 86400;
        proxy_send_timeout 86400;
        proxy_buffering off;
    }

    # FastAPI REST
    location /api/ {
        proxy_pass http://127.0.0.1:8000;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_connect_timeout 30s;
        proxy_read_timeout 300s;
    }

    # FastAPI WebSocket
    location /ws/ {
        proxy_pass http://127.0.0.1:8000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_read_timeout 86400;
        proxy_send_timeout 86400;
    }

    # GCP health-check probe path (used by LBs / MIG autoscaler)
    location = /_gcp_health {
        access_log off;
        default_type text/plain;
        return 200 "ok\n";
    }
}
EOF

mkdir -p /var/www/certbot
ln -sf "$NGINX_DIR/sites-available/tradingtv.conf" "$NGINX_DIR/sites-enabled/tradingtv.conf"
rm -f "$NGINX_DIR/sites-enabled/default"

nginx -t
systemctl reload nginx

# Request Let's Encrypt certificate if a real domain was provided and certbot is available
if command -v certbot >/dev/null && [ "$DOMAIN" != "tradingtv.local" ]; then
  echo ""
  echo "Attempting Let's Encrypt certbot for $DOMAIN..."
  certbot --nginx -n --agree-tos --redirect \
    -d "$DOMAIN" \
    -m "admin@${DOMAIN#*.}" \
    --hsts --uir || {
      echo "WARNING: Certbot failed. Continuing with HTTP-only. Run certbot manually after DNS A record points to this VM."
    }
fi

echo "TradingTV Nginx vhost installed → https://$DOMAIN"
