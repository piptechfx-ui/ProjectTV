#!/usr/bin/env bash
# =============================================================================
# GCE VM startup-script metadata (gcloud compute instances create
#   --metadata-from-file=startup-script=google/scripts/gcp-startup.sh ...)
#
# Runs on every boot, pulls code, runs install.sh, starts services.
# Safe to re-run (idempotent-ish).
# =============================================================================
set -euo pipefail

PROJECT_REPO="${PROJECT_REPO:-https://github.com/piptechfx-ui/ProjectTV.git}"
APP_DIR="/opt/tradingtv"
CHANNELS="${CHANNELS:-gold}"

logger -t tradingtv-startup "Starting TradingTV GCE provisioning"

# Ensure git/docker are present (user said they pre-installed these but we re-check)
for cmd in git docker; do
  if ! command -v $cmd >/dev/null 2>&1; then
    logger -t tradingtv-startup "Installing $cmd ..."
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -y
    apt-get install -y --no-install-recommends "$cmd"
  fi
done

# Clone or update project
if [ ! -d "$APP_DIR/.git" ]; then
  git clone --depth 1 "$PROJECT_REPO" "$APP_DIR"
else
  cd "$APP_DIR"
  git fetch --depth 1 origin main
  git reset --hard origin/main
fi

# Run install + setup if marker is absent (first boot)
if [ ! -f /etc/tradingtv.installed ]; then
  bash "$APP_DIR/google/install.sh" && touch /etc/tradingtv.installed
fi

# Start the services
bash "$APP_DIR/google/setup.sh" $CHANNELS
for ch in $CHANNELS; do
  systemctl start "tradingtv-${ch}.service" || true
done

logger -t tradingtv-startup "Startup complete. channels=$CHANNELS"
