#!/usr/bin/env python3
"""
TradingTV Watchdog

Monitors Xvfb, Chrome and FFmpeg. Checks stream health, sends heartbeats to
the backend, and restarts components on failure.

Supervises:
  - Xvfb (virtual display)
  - Google Chrome (loads TradingView / dashboard in fullscreen)
  - FFmpeg (x11grab -> YouTube RTMP)

Publishes health via HTTP POST to the backend every HEALTH_CHECK_INTERVAL
seconds. Integrates with systemd + Docker auto-restart for self-healing.
"""
from __future__ import annotations

import os
import re
import sys
import json
import time
import signal
import psutil
import logging
import argparse
import subprocess
from pathlib import Path
from datetime import datetime, timezone
from typing import Optional

import httpx


LOG_DIR = Path(os.getenv("LOG_DIR", "/var/log/stream"))
LOG_DIR.mkdir(parents=True, exist_ok=True)
STATS_FILE = Path(os.getenv("STATS_FILE", "/var/run/ffmpeg-stats.log"))

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s | %(levelname)s | %(name)s | %(message)s",
    handlers=[
        logging.FileHandler(LOG_DIR / "watchdog.log"),
        logging.StreamHandler(sys.stdout),
    ],
)
log = logging.getLogger("watchdog")

BACKEND_URL = os.getenv("BACKEND_URL", "http://backend:8000")
HEALTH_ENDPOINT = f"{BACKEND_URL}/api/stream/health"
HEALTH_INTERVAL = int(os.getenv("HEALTH_CHECK_INTERVAL", "15"))
CHANNEL = os.getenv("CHANNEL", os.path.splitext(os.path.basename(os.getenv("CHANNEL_CONFIG", "gold.json")))[0] or "gold")

MAX_RESTARTS = int(os.getenv("MAX_RESTARTS", "20"))
PROCESS_NAMES = {
    "xvfb": ["Xvfb"],
    "chrome": ["google-chrome", "chrome"],
    "ffmpeg": ["ffmpeg"],
}


class RestartCounter:
    def __init__(self, limit: int):
        self.limit = limit
        self.counts: dict[str, int] = {name: 0 for name in PROCESS_NAMES}
        self.window_start = time.time()

    def inc(self, name: str) -> bool:
        if time.time() - self.window_start > 3600:
            self.counts = {n: 0 for n in PROCESS_NAMES}
            self.window_start = time.time()
        self.counts[name] += 1
        log.warning("Restart %s (%d/%d this hour)", name, self.counts[name], self.limit)
        return self.counts[name] >= self.limit


counters = RestartCounter(MAX_RESTARTS)


def find_process(aliases: list[str]) -> Optional[psutil.Process]:
    for proc in psutil.process_iter(attrs=["name", "cmdline"]):
        try:
            name = (proc.info.get("name") or "").lower()
            cmd = " ".join(proc.info.get("cmdline") or []).lower()
            for alias in aliases:
                if alias.lower() in name or alias.lower() in cmd:
                    return proc
        except (psutil.NoSuchProcess, psutil.AccessDenied):
            continue
    return None


def process_health(name: str, aliases: list[str]) -> tuple[bool, Optional[psutil.Process]]:
    proc = find_process(aliases)
    if proc is None:
        return False, None
    try:
        if proc.status() in (psutil.STATUS_ZOMBIE, psutil.STATUS_DEAD):
            return False, proc
    except (psutil.NoSuchProcess, psutil.AccessDenied):
        return False, None
    return True, proc


def restart_component(name: str) -> bool:
    script = Path(__file__).parent / f"{name}.sh"
    if not script.exists():
        log.error("Missing restart script: %s", script)
        return False
    log.info("Restarting %s via %s", name, script.name)
    try:
        proc = find_process(PROCESS_NAMES[name])
        if proc:
            proc.terminate()
            try:
                proc.wait(timeout=5)
            except psutil.TimeoutExpired:
                proc.kill()
    except Exception as exc:  # pragma: no cover
        log.warning("Error terminating %s: %s", name, exc)

    try:
        subprocess.Popen(
            ["bash", str(script)],
            stdout=open(LOG_DIR / f"{name}-restart.log", "a"),
            stderr=subprocess.STDOUT,
            start_new_session=True,
        )
    except Exception as exc:  # pragma: no cover
        log.error("Failed to spawn %s: %s", script, exc)
        return False

    time.sleep(3 if name == "xvfb" else 8)
    alive, _ = process_health(name, PROCESS_NAMES[name])
    if not alive:
        time.sleep(7)
        alive, _ = process_health(name, PROCESS_NAMES[name])
    return alive


def read_ffmpeg_stats() -> dict:
    stats = {"ffmpeg_fps": 0.0, "bitrate_kbps": 0.0, "dropped_frames": 0}
    try:
        if not STATS_FILE.exists():
            return stats
        raw = STATS_FILE.read_text(errors="ignore")
        fps_match = re.search(r"fps=([\d.]+)", raw)
        bit_match = re.search(r"bitrate=([\d.]+)([kKmM])?bits/s", raw)
        drop_match = re.search(r"drop=(\d+)", raw)
        if fps_match:
            stats["ffmpeg_fps"] = float(fps_match.group(1))
        if bit_match:
            val = float(bit_match.group(1))
            unit = (bit_match.group(2) or "").lower()
            if unit == "m":
                val *= 1000
            stats["bitrate_kbps"] = val
        if drop_match:
            stats["dropped_frames"] = int(drop_match.group(1))
    except Exception as exc:
        log.debug("ffmpeg stats parse error: %s", exc)
    return stats


def build_health_payload(uptime: float) -> dict:
    xvfb_ok, xvfb_proc = process_health("xvfb", PROCESS_NAMES["xvfb"])
    chrome_ok, chrome_proc = process_health("chrome", PROCESS_NAMES["chrome"])
    ffmpeg_ok, ffmpeg_proc = process_health("ffmpeg", PROCESS_NAMES["ffmpeg"])

    cpu = 0.0
    mem_mb = 0.0
    for p in (xvfb_proc, chrome_proc, ffmpeg_proc):
        if p is None:
            continue
        try:
            cpu += p.cpu_percent(interval=0.1)
            mem_mb += p.memory_info().rss / (1024 * 1024)
        except (psutil.NoSuchProcess, psutil.AccessDenied):
            continue

    stats = read_ffmpeg_stats()

    if not ffmpeg_ok:
        status = "ERROR"
        error = "FFmpeg not running"
    elif not chrome_ok:
        status = "RESTARTING"
        error = "Chrome not running"
    elif not xvfb_ok:
        status = "RESTARTING"
        error = "Xvfb not running"
    else:
        status = "STREAMING"
        error = None

    payload = {
        "channel": CHANNEL,
        "status": status,
        "uptime_seconds": int(uptime),
        "cpu_percent": round(cpu, 2),
        "memory_mb": round(mem_mb, 2),
        "ffmpeg_fps": round(stats["ffmpeg_fps"], 2),
        "bitrate_kbps": round(stats["bitrate_kbps"], 2),
        "dropped_frames": stats["dropped_frames"],
        "last_heartbeat": datetime.now(timezone.utc).timestamp(),
        "error_message": error,
    }
    return payload, (xvfb_ok, chrome_ok, ffmpeg_ok)


def publish(payload: dict) -> None:
    try:
        r = httpx.post(HEALTH_ENDPOINT, json=payload, timeout=5.0)
        if r.status_code < 300:
            log.info("Health published: %s (fps=%.1f cpu=%.1f)", payload["status"], payload["ffmpeg_fps"], payload["cpu_percent"])
        else:
            log.warning("Health POST failed HTTP %s: %s", r.status_code, r.text[:120])
    except Exception as exc:
        log.debug("Health publish error (backend down?): %s", exc)


def ensure_all_running() -> None:
    for name, aliases in PROCESS_NAMES.items():
        ok, _ = process_health(name, aliases)
        if not ok:
            if counters.inc(name):
                log.critical("%s reached restart limit; exiting to let Docker/systemd restart the whole container.", name)
                sys.exit(2)
            restart_component(name)


def run(interval: int) -> None:
    log.info("TradingTV Watchdog starting for channel=%s, interval=%ss", CHANNEL, interval)
    start_ts = time.time()

    def _graceful(signum, frame):
        log.info("Received signal %s; shutting down.", signum)
        sys.exit(0)

    signal.signal(signal.SIGTERM, _graceful)
    signal.signal(signal.SIGINT, _graceful)

    while True:
        try:
            uptime = time.time() - start_ts
            payload, oks = build_health_payload(uptime)
            publish(payload)
            if not all(oks):
                ensure_all_running()
        except Exception as exc:
            log.exception("Watchdog iteration failed: %s", exc)
        time.sleep(interval)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="TradingTV Stream Watchdog")
    parser.add_argument("--interval", type=int, default=HEALTH_INTERVAL)
    args = parser.parse_args()
    run(args.interval)
