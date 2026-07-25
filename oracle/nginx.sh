#!/usr/bin/env bash
set -euo pipefail

# =============================================================================
# Nginx vhost installer with optional Let's Encrypt cert
# Usage: DOMAIN=tv.example.com bash nginx.sh
# =============================================================================

DOMAIN="${DOMAIN:-tradingtv.local}"
APP_DIR="${APP_DIR:-/opt/tradingtv}"
NGINX_DIR="/etc/nginx"

echo "Installing TradingTV nginx vhost for $DOMAIN"

cat > "$NGINX_DIR/sites-available/tradingtv.conf" <<EOF
server {
    listen 80;
    listen [::]:80;
    server_name $DOMAIN;

    client_max_body_size 100M;

    access_log /var/log/nginx/tradingtv-access.log;
    error_log  /var/log/nginx/tradingtv-error.log;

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
    }

    location /api/ {
        proxy_pass http://127.0.0.1:8000;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }

    location /ws/ {
        proxy_pass http://127.0.0.1:8000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_read_timeout 86400;
        proxy_send_timeout 86400;
    }
}
EOF

ln -sf "$NGINX_DIR/sites-available/tradingtv.conf" "$NGINX_DIR/sites-enabled/tradingtv.conf"
rm -f "$NGINX_DIR/sites-enabled/default"

nginx -t && systemctl reload nginx

if command -v certbot >/dev/null && [ "$DOMAIN" != "tradingtv.local" ]; then
  read -r -t 15 -p "Request Let's Encrypt certificate for $DOMAIN? (y/N, 15s timeout) " REPLY || REPLY="n"
  if [[ "$REPLY" =~ ^[Yy]$ ]]; then
    certbot --nginx --non-interactive --agree-tos --redirect -d "$DOMAIN" -m "admin@$DOMAIN" || true
  fi
fi

echo "TradingTV nginx vhost installed."
