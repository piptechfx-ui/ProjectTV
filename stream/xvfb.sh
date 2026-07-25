#!/usr/bin/env bash
set -euo pipefail

LOG_DIR="${LOG_DIR:-/var/log/stream}"
DISPLAY="${DISPLAY:-:99}"
SCREEN="${SCREEN:-0}"
RESOLUTION="${STREAM_RESOLUTION:-1920x1080}"
COLOR_DEPTH="${COLOR_DEPTH:-24}"
PID_FILE="/var/run/xvfb.pid"

mkdir -p "$LOG_DIR"
LOG_FILE="$LOG_DIR/xvfb.log"

echo "[$(date -Iseconds)] Starting Xvfb on $DISPLAY at $RESOLUTION $COLOR_DEPTH-bit" | tee -a "$LOG_FILE"

cleanup() {
  echo "[$(date -Iseconds)] Stopping Xvfb..." | tee -a "$LOG_FILE"
  if [ -f "$PID_FILE" ]; then
    kill "$(cat "$PID_FILE")" 2>/dev/null || true
    rm -f "$PID_FILE"
  fi
}
trap cleanup EXIT

if [ -f "$PID_FILE" ] && kill -0 "$(cat "$PID_FILE")" 2>/dev/null; then
  echo "[$(date -Iseconds)] Xvfb already running on $DISPLAY (PID $(cat "$PID_FILE"))" | tee -a "$LOG_FILE"
  exit 0
fi

Xvfb "$DISPLAY" \
  -screen "$SCREEN" "${RESOLUTION}x${COLOR_DEPTH}" \
  -ac \
  -nolisten tcp \
  +extension GLX \
  +extension RANDR \
  +extension RENDER >>"$LOG_FILE" 2>&1 &

XVFB_PID=$!
echo "$XVFB_PID" > "$PID_FILE"

sleep 1.5

if ! kill -0 "$XVFB_PID" 2>/dev/null; then
  echo "[$(date -Iseconds)] ERROR: Xvfb failed to start" | tee -a "$LOG_FILE"
  exit 1
fi

echo "[$(date -Iseconds)] Xvfb started on $DISPLAY (PID $XVFB_PID)" | tee -a "$LOG_FILE"

while kill -0 "$XVFB_PID" 2>/dev/null; do
  sleep 5
done
