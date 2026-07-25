#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="${LOG_DIR:-/var/log/stream}"
mkdir -p "$LOG_DIR"

export LOG_DIR DISPLAY STREAM_RESOLUTION STREAM_FPS STREAM_BITRATE AUDIO_BITRATE
export YOUTUBE_RTMP_URL YOUTUBE_STREAM_KEY TRADINGVIEW_URL FRONTEND_URL

echo "========================================================" | tee -a "$LOG_DIR/stream.log"
echo "[$(date -Iseconds)] TradingTV Stream Layer starting" | tee -a "$LOG_DIR/stream.log"
echo "========================================================" | tee -a "$LOG_DIR/stream.log"

cleanup() {
  echo "[$(date -Iseconds)] Stream layer shutting down..." | tee -a "$LOG_DIR/stream.log"
  pkill -f xvfb.sh || true
  pkill -f chrome.sh || true
  pkill -f ffmpeg.sh || true
  pkill -f watchdog.py || true
  pkill -9 -f Xvfb || true
  pkill -9 -f "google-chrome" || true
  pkill -9 -f ffmpeg || true
  echo "[$(date -Iseconds)] Stream layer stopped." | tee -a "$LOG_DIR/stream.log"
}
trap cleanup EXIT

start_background() {
  local name="$1"
  local script="$2"
  local log="$LOG_DIR/${name}.stdout.log"
  echo "[$(date -Iseconds)] Starting $name..." | tee -a "$LOG_DIR/stream.log"
  nohup bash "$script" >> "$log" 2>&1 &
  echo $!
}

start_background "xvfb"    "$SCRIPT_DIR/xvfb.sh"
XVFB_PID=$!
sleep 2

start_background "chrome"  "$SCRIPT_DIR/chrome.sh"
CHROME_PID=$!
sleep 10

start_background "ffmpeg"  "$SCRIPT_DIR/ffmpeg.sh"
FFMPEG_PID=$!

echo "[$(date -Iseconds)] Starting watchdog..." | tee -a "$LOG_DIR/stream.log"
python3 "$SCRIPT_DIR/watchdog.py" &
WATCHDOG_PID=$!

wait_any() {
  while :; do
    for pid in $XVFB_PID $CHROME_PID $FFMPEG_PID $WATCHDOG_PID; do
      if ! kill -0 "$pid" 2>/dev/null; then
        return
      fi
    done
    sleep 2
  done
}

echo "[$(date -Iseconds)] All components started. Monitoring..." | tee -a "$LOG_DIR/stream.log"
wait_any

echo "[$(date -Iseconds)] A process exited. Triggering restart sequence..." | tee -a "$LOG_DIR/stream.log"
exit 1
