#!/usr/bin/env bash
set -euo pipefail

# =============================================================================
# One-command deployment helper
# Usage:
#   ./deploy gold             # start/restart the gold channel locally
#   ./deploy gold --remote    # deploy gold to the Oracle VM via SSH
#   ./deploy gold nasdaq btc  # multi-channel
# =============================================================================

CHANNELS=()
REMOTE=0

for arg in "$@"; do
  case "$arg" in
    --remote|-r) REMOTE=1 ;;
    -*) echo "Unknown flag: $arg"; exit 2 ;;
    *) CHANNELS+=("$arg") ;;
  esac
done

if [ ${#CHANNELS[@]} -eq 0 ]; then
  echo "Usage: $0 <channel> [channel2 ...] [--remote]"
  echo "  channels: gold nasdaq forex btc"
  exit 1
fi

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"

for ch in "${CHANNELS[@]}"; do
  if [ ! -f "config/${ch}.json" ]; then
    echo "ERROR: config/${ch}.json does not exist"
    exit 1
  fi
done

if [ "$REMOTE" -eq 1 ]; then
  echo "Deploying ${CHANNELS[*]} -> Oracle VM"
  bash oracle/docker/deploy.sh "${CHANNELS[@]}"
  exit 0
fi

echo "Starting locally: ${CHANNELS[*]}"

if [ ! -f .env ]; then
  cp .env.example .env
  echo "Created default .env — configure keys then re-run"
fi

# Export first channel; docker-compose only spins up one stream container.
export CHANNEL_CONFIG="config/${CHANNELS[0]}.json"

if ! docker compose version >/dev/null 2>&1; then
  echo "ERROR: docker compose not found. Install Docker first."
  exit 1
fi

docker compose up -d --build --remove-orphans

echo "Done."
echo "  Dashboard: http://localhost:3000"
echo "  API docs:  http://localhost:8000/api/docs"
echo "  Webhook:   POST http://localhost:8000/api/webhook/tradingview"
