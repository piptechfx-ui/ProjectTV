#!/usr/bin/env bash
set -euo pipefail

# =============================================================================
# One-command deployment helper
# Usage:
#   ./deploy gold                         # start/restart the gold channel locally
#   ./deploy gold --remote               # deploy gold to Oracle VM (SSH)
#   ./deploy gold --gcloud               # deploy gold to Google Cloud (gcloud or SSH)
#   ./deploy gold nasdaq btc             # multi-channel (local only)
# =============================================================================

CHANNELS=()
REMOTE_ORACLE=0
REMOTE_GCP=0

for arg in "$@"; do
  case "$arg" in
    --remote|--oracle|-r|-o) REMOTE_ORACLE=1 ;;
    --gcloud|--gcp|-g)       REMOTE_GCP=1 ;;
    -*) echo "Unknown flag: $arg"; exit 2 ;;
    *) CHANNELS+=("$arg") ;;
  esac
done

if [ ${#CHANNELS[@]} -eq 0 ]; then
  echo "Usage: $0 <channel> [channel2 ...] [--remote | --gcloud]"
  echo "  channels: gold nasdaq forex btc"
  echo "  --remote   Oracle Cloud VM via oracle/docker/deploy.sh"
  echo "  --gcloud   Google Cloud via google/scripts/deploy.sh (set GOOGLE_VM or GCP_VM_IP env)"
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

if [ "$REMOTE_ORACLE" -eq 1 ]; then
  echo "Deploying ${CHANNELS[*]} -> Oracle VM"
  bash oracle/docker/deploy.sh "${CHANNELS[@]}"
  exit 0
fi

if [ "$REMOTE_GCP" -eq 1 ]; then
  echo "Deploying ${CHANNELS[*]} -> Google Cloud"
  bash google/scripts/deploy.sh "${CHANNELS[@]}"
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
