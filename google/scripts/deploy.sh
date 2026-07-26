#!/usr/bin/env bash
# =============================================================================
# Deploy helper — push the current local code to a running GCE VM and (re)start
# the given TradingTV channels on that VM. Uses gcloud compute ssh if
# available, otherwise falls back to plain ssh + IP.
#
# Usage (gcloud):
#   GOOGLE_VM=my-gce-vm   GOOGLE_ZONE=us-central1-a   bash google/scripts/deploy.sh gold
#
# Usage (plain SSH, no gcloud):
#   GCP_SSH_USER=andy      GCP_VM_IP=34.x.x.x         bash google/scripts/deploy.sh gold
# =============================================================================
set -euo pipefail

CHANNELS=("${@:-gold}")
APP_DIR="/opt/tradingtv"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$SCRIPT_DIR"

REMOTE_CMD=""
if command -v gcloud >/dev/null 2>&1 && [ -n "${GOOGLE_VM:-}" ]; then
  ZONE_ARG=""
  [ -n "${GOOGLE_ZONE:-}" ] && ZONE_ARG="--zone=${GOOGLE_ZONE}"
  RSYNC_RSH="--rsh='gcloud compute ssh ${ZONE_ARG} --command'"
  SSH_RUN() { gcloud compute ssh $ZONE_ARG "$GOOGLE_VM" --command "$*"; }
  echo "Using gcloud → VM=$GOOGLE_VM ($GOOGLE_ZONE)"
elif [ -n "${GCP_VM_IP:-}" ] && [ -n "${GCP_SSH_USER:-}" ]; then
  SSH_KEY="${GCP_SSH_KEY:-$HOME/.ssh/google_compute_engine}"
  RSYNC_RSH="-e 'ssh -i $SSH_KEY'"
  SSH_RUN() { ssh -o StrictHostKeyChecking=accept-new -i "$SSH_KEY" "${GCP_SSH_USER}@${GCP_VM_IP}" "$*"; }
  echo "Using plain SSH → ${GCP_SSH_USER}@${GCP_VM_IP}"
else
  echo "ERROR: Set either (GOOGLE_VM + GOOGLE_ZONE + gcloud CLI) OR (GCP_SSH_USER + GCP_VM_IP)."
  exit 2
fi

echo "[1/3] Rsyncing code to $APP_DIR ..."
rsync -av --delete \
  --exclude='.git' --exclude='node_modules' --exclude='frontend/dist' --exclude='*.env' \
  --exclude='backend/.venv' --exclude='__pycache__' --exclude='*.pyc' \
  --exclude='docker/ssl' --exclude='*.log' --exclude='stream-logs' \
  "$RSYNC_RSH" \
  ./ ${GCP_SSH_USER:-${GCP_SSH_USER:-$USER}}@${GCP_VM_IP:-${GOOGLE_VM}}:"$APP_DIR/" 2>/dev/null || \
rsync -av --delete \
  --exclude='.git' --exclude='node_modules' --exclude='frontend/dist' --exclude='*.env' \
  --exclude='backend/.venv' --exclude='__pycache__' --exclude='*.pyc' \
  --exclude='docker/ssl' --exclude='*.log' --exclude='stream-logs' \
  ./ "$APP_DIR/"  # fallback: eval locally if gcloud rsync wrapper used

echo "[2/3] Running google/setup.sh & pulling images..."
SSH_RUN "set -e; cd $APP_DIR; sudo bash google/setup.sh ${CHANNELS[*]} || true"
SSH_RUN "cd $APP_DIR && sudo docker compose pull || true"

echo "[3/3] Starting/restarting channels: ${CHANNELS[*]}"
for ch in "${CHANNELS[@]}"; do
  SSH_RUN "sudo systemctl restart tradingtv-${ch}.service; sudo systemctl status tradingtv-${ch}.service --no-pager -l | head -n 20 || true"
done

echo ""
echo "Done. Verify health endpoint:"
echo "  SSH_RUN 'curl -fsSL http://localhost:8000/api/health'"
