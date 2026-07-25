# TradingTV

> Open-source 24/7 live-trading platform that streams **TradingView** charts with your **Pine Script** indicators straight to **YouTube** — with TV-style overlays, real-time signal annotations, and zero-touch auto-recovery. Built for Oracle Cloud, deployable with one command.

---

## ✨ Features

| Feature | Status | Description |
|---|---|---|
| 🔴 YouTube Livestream | ✅ | 1080p @ 30fps via FFmpeg + RTMP |
| 📈 TradingView Chart | ✅ | Headless Chrome loads your saved layout with Pine Scripts |
| 🧠 Your Pine Scripts | ✅ | Plugin-based indicators with `plugin.json` + `.pine` files |
| ⚡ Live Trade Annotations | ✅ | Webhook-driven signals, real-time SL / TP1 / TP2 / TP3 updates |
| 🎨 TV-style Overlay | ✅ | React + Tailwind dashboard: signal, win-rate, timer, history, QR, subscribe |
| 🛡️ Crash Auto-Recovery | ✅ | `systemd` → Python watchdog → Xvfb / Chrome / FFmpeg restarts |
| 🌐 Multi-Channel | ✅ | Gold · NASDAQ · Forex · BTC — each with its own config/stream |
| 🚀 One-Command Deploy | ✅ | `./deploy gold` or CI pushes main to Oracle VM automatically |
| 📊 Stats Engine | ✅ | Win rate, P&L, profit factor, expectancy, best/worst, streaks |
| 🔔 Notifications | ✅ | Telegram, Discord, WhatsApp (Twilio/Meta) via plugin outputs |
| 🧩 Plugin Architecture | ✅ | `indicators/`, `overlays/`, `outputs/` — plug in your own logic |
| 🤖 AI Commentary | 🚧 | LLM-generated market narration from signal history (future) |
| 🎬 Auto Highlight Reels | 🚧 | Daily recap videos from closed trades (future) |

---

## 🏗️ Architecture

```
┌──────────────────────────────────────────────────────────────────────────┐
│                         Oracle Cloud ARM VM (Ubuntu 24.04)                │
│                                                                          │
│  ┌────────────── systemd (per channel service) ──────────────┐           │
│  │                                                            │           │
│  │  watchgod ──►  Xvfb (DISPLAY :99)                         │           │
│  │                  │                                         │           │
│  │                  └─► Chrome (TradingView + Pine Scripts)  │           │
│  │                        │                                    │           │
│  │                        └─► FFmpeg x11grab ──► YouTube RTMP│           │
│  │                                                            │           │
│  └────────────────────────────────────────────────────────────┘           │
│                                                                          │
│  Docker Compose                                                           │
│  ├─ FastAPI backend     :8000  ─► Redis, Supabase, WebSockets            │
│  ├─ React dashboard     :3000  ─► Tailwind, Framer Motion                │
│  ├─ Nginx reverse-proxy :80/443                                          │
│  └─ Redis in-memory cache                                                 │
│                                                                          │
│  TradingView Webhooks ──► /api/webhook/tradingview ──► Signal Broadcast  │
└──────────────────────────────────────────────────────────────────────────┘
```

### Folder Layout

```
TradingTV/
├─ docker/                   Dockerfiles for backend / frontend / stream
├─ backend/                  FastAPI application
│  └─ app/
│     ├─ api/                REST routes (signals, statistics, stream health)
│     ├─ models/             Pydantic (trade, stats, webhook, stream)
│     ├─ websocket/          Connection manager + routes
│     ├─ alerts/             TradingView webhook ingress
│     ├─ statistics/         Performance calculator
│     ├─ database/           Supabase + Redis clients
│     ├─ services/           Trade, Statistics, Notification, StreamHealth
│     ├─ config.py           pydantic-settings env loader
│     └─ main.py             FastAPI entrypoint
├─ frontend/                 Vite + React 18 + TypeScript + Tailwind
│  └─ src/
│     ├─ components/
│     ├─ pages/              DashboardPage
│     ├─ hooks/              useTradingWebSocket, useSessionTimer
│     ├─ store/              Zustand trading store + channel configs
│     ├─ layouts/            StreamLayout (nav, live status, channel tabs)
│     └─ widgets/            LiveSignal, WinRate, CurrentTrade, SessionTimer,
│                            NewsCountdown, Statistics, TradeHistory, QRCode,
│                            Logo, SubscribeAnimation
├─ stream/
│  ├─ xvfb.sh                Virtual display (Xvfb)
│  ├─ chrome.sh              Headless Chrome in fullscreen (CDP :9222)
│  ├─ ffmpeg.sh              x11grab → libx264 → RTMP + auto-restart loop
│  ├─ start-stream.sh        Orchestrates all three; exits on any failure
│  └─ watchdog.py            Health monitor: restarts components, posts
│                            to /api/stream/health every 15s
├─ scripts/deploy.sh         "./deploy gold" (local or --remote to Oracle)
├─ oracle/
│  ├─ install.sh             Fresh-VM provisioner (Docker, Chrome, Nginx…)
│  ├─ setup.sh               ./setup.sh gold nasdaq → systemd + firewall + nginx
│  ├─ firewall.sh            UFW lockdown (SSH + HTTP/S only)
│  ├─ nginx.sh               Nginx vhost + optional Let's Encrypt
│  ├─ systemd/               tradingtv@.service template + target unit
│  └─ docker/deploy.sh       CI-safe deploy script
├─ config/                   Per-channel manifests
│  ├─ gold.json              XAUUSD · 15m · New York session
│  ├─ nasdaq.json            NAS100 · 15m · NY session
│  ├─ forex.json             EURUSD · 15m · London overlap
│  └─ btc.json               BTCUSDT · 1h · 24/7
├─ plugins/                  Discoverable extensions
│  ├─ indicators/            { gold, nasdaq, forex }_strategy  (plugin.json + Pine)
│  ├─ overlays/              news_ticker, trade_panel, session_clock
│  └─ outputs/               youtube, telegram, discord, whatsapp
├─ .github/workflows/ci-cd.yml
│                            Build images → push to GHCR → deploy Oracle → verify health
├─ docker-compose.yml
└─ README.md
```

---

## 🚀 Quick Start (Local)

### Prerequisites
- [Docker](https://docs.docker.com/get-docker/) 26+ with Compose v2
- A YouTube stream key (just for production; local mode runs FFmpeg to `/dev/null`)

### 1. Clone

```bash
git clone https://github.com/your-user/ProjectTV.git && cd ProjectTV
```

### 2. Configure

```bash
cp .env.example .env
# Open .env and set at least:
#   YOUTUBE_STREAM_KEY (for production RTMP)
#   TRADINGVIEW_URL   (your saved TradingView chart link with Pine Scripts)
```

### 3. Deploy (one command)

```bash
chmod +x scripts/deploy.sh stream/*.sh oracle/*.sh oracle/*/*.sh 2>/dev/null || true
./scripts/deploy.sh gold
```

### 4. Open

| Service | URL |
|---|---|
| Dashboard | http://localhost:3000 |
| Backend docs (Swagger) | http://localhost:8000/api/docs |
| Health | http://localhost:8000/api/health |
| Webhook endpoint | `POST http://localhost:8000/api/webhook/tradingview` |

---

## 🧪 Send a Test Signal

```bash
curl -X POST http://localhost:8000/api/webhook/tradingview \
  -H 'Content-Type: application/json' \
  -d '{
    "secret": "your-webhook-secret",
    "channel": "gold",
    "symbol": "XAUUSD",
    "direction": "BUY",
    "entry": 3372.50,
    "sl":    3362.50,
    "tp1":   3382.50,
    "tp2":   3392.50,
    "tp3":   3402.50,
    "timeframe": "15m",
    "comment": "Breakout of 4h resistance + EMA cross",
    "strategy": "gold_strategy"
  }'
```

You'll see it appear instantly on the dashboard via WebSocket.

---

## ☁️ Deploy to Oracle Cloud (Always-Free ARM)

### Step 1 — Provision the VM
1. Create an **A1.Flex** ARM instance with **4 OCPUs / 24 GB RAM / 200 GB boot** (Ubuntu 24.04 LTS).
2. Attach a public IP and download your SSH key.

### Step 2 — Install base packages (once per VM)

```bash
scp -i ~/.ssh/oracle.key oracle/*.sh ubuntu@YOUR_VM_IP:/tmp/
ssh -i ~/.ssh/oracle.key ubuntu@YOUR_VM_IP
sudo bash /tmp/install.sh
```

### Step 3 — Copy repo, setup services

```bash
# On your machine:
rsync -av -e 'ssh -i ~/.ssh/oracle.key' ./ ubuntu@YOUR_VM_IP:/opt/tradingtv/

# On the VM:
sudo bash /opt/tradingtv/oracle/setup.sh gold nasdaq btc

# Configure environment:
sudo -u tradingtv nano /opt/tradingtv/.env

# Go live:
sudo systemctl start tradingtv-gold
journalctl -u tradingtv-gold -f   # watch live logs
sudo systemctl status tradingtv-gold tradingtv-nasdaq tradingtv-btc
```

### Step 4 — Domain + SSL
```bash
sudo DOMAIN=tv.yourdomain.com bash /opt/tradingtv/oracle/nginx.sh
# When prompted, say "Y" to Let's Encrypt cert.
```

### 🔁 Automated via GitHub Actions

Pushes to `main` automatically:
1. Lint + type-check backend and frontend
2. Build multi-arch images (AMD64 + ARM64) and push to **GHCR**
3. SSH to Oracle, pull latest, restart services, verify `/api/health`

Secrets required under **Repo → Settings → Secrets**:

| Secret | Description |
|---|---|
| `ORACLE_SSH_KEY`  | Private key with access to your VM |
| `ORACLE_VM_IP`    | Public IPv4 of the VM |
| `ORACLE_SSH_USER` | Usually `ubuntu` |
| `PRODUCTION_ENV`  | Entire `.env` file content |
| `DOMAIN_NAME`     | Used for HTTPS health verify (e.g. `tv.example.com`) |

---

## 🧩 Plugin System

Each plugin exposes a `plugin.json` manifest. Place one under `plugins/{indicators,overlays,outputs}/<name>/`
and it will be auto-discovered.

### Example — Indicator
```
plugins/indicators/my_strategy/
├─ plugin.json       # risk mgmt, session filters, webhook template
└─ strategy.pine     # Pine Script v5 with alert() calls
```

### Example — Output
```
plugins/outputs/slack/
└─ plugin.json       # configure events, tokens, formatting
```

The Python loader in `plugins/__init__.py` discovers manifests and can import
a companion `plugin.py` module per package. Use this to wire custom outputs:

```python
from plugins import discover, load_module

for manifest in discover("outputs"):
    mod = load_module(manifest)
    if mod and hasattr(mod, "send"):
        mod.send(signal)
```

---

## 🛡️ Auto-Recovery Chain

1. **systemd** restarts the channel service if `start-stream.sh` exits
2. **start-stream.sh** runs Xvfb → Chrome → FFmpeg in parallel; exits if any dies
3. **watchdog.py** (every 15 s):
   - Probes Xvfb / Chrome / FFmpeg via `psutil`
   - Parses FFmpeg `-progress` stats for FPS, bitrate, dropped frames
   - POSTs health payload to `/api/stream/health`
   - If a component is dead: restarts it individually
   - If MAX_RESTARTS hit in 1 hour: exits, letting systemd restart the whole container
4. **FFmpeg's own while-loop** re-connects YouTube RTMP indefinitely on disconnects

> Under normal operation the only maintenance is turning off the TV.

---

## 📡 TradingView Webhook Setup

In **TradingView → Alerts**:
1. Open the chart that has your Pine Script strategy
2. Create an alert on the strategy's order condition
3. Under **Alert actions** tick **Webhook URL**
4. Set URL to:
   ```
   https://YOUR_DOMAIN/api/webhook/tradingview
   ```
5. In the **Message** paste the JSON template from `plugins/indicators/<yours>/plugin.json`
   → `webhook.alert_message_template` (it uses TradingView's `{{mustache}}` vars).

---

## 🧪 Development

### Backend (Hot-reload)
```bash
cd backend
python -m venv .venv && . .venv/bin/activate
pip install -r requirements.txt
uvicorn app.main:app --reload --port 8000
```

### Frontend (Hot-reload)
```bash
cd frontend
npm install && npm run dev
# Visit http://localhost:5173 → proxies /api and /ws to :8000
```

### Streaming (Linux only, or inside container)
```bash
# Use docker-compose:
docker compose up --build stream
```

---

## 📜 License

MIT © 2025 TradingTV Contributors.

> This software is intended for educational and informational purposes only.
> Trading involves substantial risk. Always do your own due diligence.
