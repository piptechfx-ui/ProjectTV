#!/usr/bin/env bash
set -euo pipefail

LOG_DIR="${LOG_DIR:-/var/log/stream}"
DISPLAY="${DISPLAY:-:99}"
INPUT_FPS="${STREAM_FPS:-30}"
INPUT_RESOLUTION="${STREAM_RESOLUTION:-1920x1080}"
OUTPUT_BITRATE="${STREAM_BITRATE:-6000k}"
AUDIO_BITRATE="${AUDIO_BITRATE:-128k}"
KEYFRAME_INTERVAL=$((INPUT_FPS * 2))

RTMP_URL="${YOUTUBE_RTMP_URL:-rtmp://a.rtmp.youtube.com/live2}"
STREAM_KEY="${YOUTUBE_STREAM_KEY:-}"
FULL_RTMP="$RTMP_URL/$STREAM_KEY"

PID_FILE="/var/run/ffmpeg.pid"
STATS_FILE="/var/run/ffmpeg-stats.log"

mkdir -p "$LOG_DIR"
LOG_FILE="$LOG_DIR/ffmpeg.log"

echo "[$(date -Iseconds)] Starting FFmpeg encoder -> ${RTMP_URL}/****" | tee -a "$LOG_FILE"
echo "[$(date -Iseconds)] Input: x11grab $DISPLAY @ $INPUT_RESOLUTION ${INPUT_FPS}fps" | tee -a "$LOG_FILE"
echo "[$(date -Iseconds)] Output: $OUTPUT_BITRATE video / $AUDIO_BITRATE audio" | tee -a "$LOG_FILE"

cleanup() {
  echo "[$(date -Iseconds)] Stopping FFmpeg..." | tee -a "$LOG_FILE"
  if [ -f "$PID_FILE" ]; then
    PID=$(cat "$PID_FILE")
    kill -INT "$PID" 2>/dev/null || true
    sleep 3
    kill -9 "$PID" 2>/dev/null || true
    rm -f "$PID_FILE"
  fi
}
trap cleanup EXIT

while :; do
  if [ -z "$STREAM_KEY" ]; then
    echo "[$(date -Iseconds)] WARNING: YOUTUBE_STREAM_KEY not set. Streaming to null (testing mode)." | tee -a "$LOG_FILE"
    OUTPUT="-f null -"
  else
    OUTPUT=(
      -f flv
      "$FULL_RTMP"
    )
  fi

  : > "$STATS_FILE"

  ffmpeg \
    -hide_banner \
    -loglevel info \
    -y \
    -f x11grab \
    -framerate "$INPUT_FPS" \
    -video_size "$INPUT_RESOLUTION" \
    -draw_mouse 0 \
    -i "$DISPLAY" \
    -f lavfi \
    -i "anullsrc=channel_layout=stereo:sample_rate=44100" \
    -c:v libx264 \
    -preset veryfast \
    -tune zerolatency \
    -pix_fmt yuv420p \
    -g "$KEYFRAME_INTERVAL" \
    -keyint_min "$KEYFRAME_INTERVAL" \
    -sc_threshold 0 \
    -b:v "$OUTPUT_BITRATE" \
    -maxrate "$OUTPUT_BITRATE" \
    -bufsize "$(echo "$OUTPUT_BITRATE" | sed 's/k/000/' | awk '{printf "%.0fk", $1 * 2}')" \
    -s "$INPUT_RESOLUTION" \
    -r "$INPUT_FPS" \
    -c:a aac \
    -b:a "$AUDIO_BITRATE" \
    -ar 44100 \
    -shortest \
    -stats_period 1 \
    -progress "$STATS_FILE" \
    "${OUTPUT[@]}" \
    >>"$LOG_FILE" 2>&1 &

  FFMPEG_PID=$!
  echo "$FFMPEG_PID" > "$PID_FILE"

  echo "[$(date -Iseconds)] FFmpeg started (PID $FFMPEG_PID)" | tee -a "$LOG_FILE"

  while kill -0 "$FFMPEG_PID" 2>/dev/null; do
    sleep 2
  done

  EXIT_CODE=$?
  echo "[$(date -Iseconds)] FFmpeg exited with code $EXIT_CODE. Restarting in 3s..." | tee -a "$LOG_FILE"
  rm -f "$PID_FILE"
  sleep 3
done
