#!/usr/bin/env bash
set -euo pipefail

LOG_DIR="${LOG_DIR:-/var/log/stream}"
DISPLAY="${DISPLAY:-:99}"
TRADINGVIEW_URL="${TRADINGVIEW_URL:-http://frontend:3000}"
CHROME_DEBUG_PORT="${CHROME_DEBUG_PORT:-9222}"
USER_DATA_DIR="${USER_DATA_DIR:-/tmp/chrome-profile}"
PID_FILE="/var/run/chrome.pid"
WINDOW_SIZE="${STREAM_RESOLUTION:-1920,1080}"

mkdir -p "$LOG_DIR" "$USER_DATA_DIR"
LOG_FILE="$LOG_DIR/chrome.log"

echo "[$(date -Iseconds)] Starting Google Chrome on $DISPLAY" | tee -a "$LOG_FILE"
echo "[$(date -Iseconds)] URL: $TRADINGVIEW_URL" | tee -a "$LOG_FILE"

cleanup() {
  echo "[$(date -Iseconds)] Stopping Chrome..." | tee -a "$LOG_FILE"
  if [ -f "$PID_FILE" ]; then
    PID=$(cat "$PID_FILE")
    kill "$PID" 2>/dev/null || true
    sleep 1
    kill -9 "$PID" 2>/dev/null || true
    rm -f "$PID_FILE"
  fi
  pkill -9 -f "google-chrome" 2>/dev/null || true
}
trap cleanup EXIT

if [ -f "$PID_FILE" ] && kill -0 "$(cat "$PID_FILE")" 2>/dev/null; then
  echo "[$(date -Iseconds)] Chrome already running (PID $(cat "$PID_FILE"))" | tee -a "$LOG_FILE"
  exit 0
fi

export DISPLAY
export QT_QPA_PLATFORM=offscreen

google-chrome \
  --display="$DISPLAY" \
  --no-sandbox \
  --disable-gpu \
  --disable-dev-shm-usage \
  --disable-setuid-sandbox \
  --no-first-run \
  --no-default-browser-check \
  --disable-infobars \
  --disable-extensions \
  --disable-background-networking \
  --disable-component-update \
  --disable-default-apps \
  --disable-sync \
  --disable-translate \
  --hide-scrollbars \
  --mute-audio \
  --ignore-certificate-errors \
  --allow-running-insecure-content \
  --disable-web-security \
  --user-data-dir="$USER_DATA_DIR" \
  --remote-debugging-address=0.0.0.0 \
  --remote-debugging-port="$CHROME_DEBUG_PORT" \
  --window-size="$WINDOW_SIZE" \
  --window-position=0,0 \
  --app="$TRADINGVIEW_URL" \
  --start-fullscreen \
  >>"$LOG_FILE" 2>&1 &

CHROME_PID=$!
echo "$CHROME_PID" > "$PID_FILE"

sleep 8

if ! kill -0 "$CHROME_PID" 2>/dev/null; then
  echo "[$(date -Iseconds)] ERROR: Chrome failed to start" | tee -a "$LOG_FILE"
  exit 1
fi

READY=0
for i in {1..30}; do
  if curl -s "http://localhost:${CHROME_DEBUG_PORT}/json/version" >/dev/null 2>&1; then
    READY=1
    break
  fi
  sleep 1
done

if [ "$READY" -ne 1 ]; then
  echo "[$(date -Iseconds)] WARNING: Chrome debug port not responsive, but process alive" | tee -a "$LOG_FILE"
else
  echo "[$(date -Iseconds)] Chrome CDP ready on :$CHROME_DEBUG_PORT" | tee -a "$LOG_FILE"
fi

while kill -0 "$CHROME_PID" 2>/dev/null; do
  sleep 10
done
