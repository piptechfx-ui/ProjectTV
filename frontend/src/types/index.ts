export type TradeDirection = 'BUY' | 'SELL';
export type TradeStatus =
  | 'PENDING'
  | 'ACTIVE'
  | 'TP1_HIT'
  | 'TP2_HIT'
  | 'TP3_HIT'
  | 'TP_HIT'
  | 'SL_HIT'
  | 'CLOSED';
export type SignalSource = 'TRADINGVIEW' | 'MANUAL' | 'PINE_SCRIPT';
export type StreamStatus = 'OFFLINE' | 'CONNECTING' | 'STREAMING' | 'ERROR' | 'RESTARTING';

export interface TradeSignal {
  id?: string;
  channel: string;
  direction: TradeDirection;
  entry: number;
  sl?: number | null;
  tp1?: number | null;
  tp2?: number | null;
  tp3?: number | null;
  rr?: number | null;
  status: TradeStatus;
  source: SignalSource;
  symbol: string;
  timeframe: string;
  comment?: string | null;
  timestamp: string;
}

export interface TradeHistoryItem {
  signal_id: string;
  channel: string;
  direction: TradeDirection;
  entry: number;
  exit_price?: number | null;
  pnl_pips?: number | null;
  pnl_percent?: number | null;
  result?: string | null;
  opened_at: string;
  closed_at?: string | null;
}

export interface Statistics {
  channel: string;
  total_trades: number;
  wins: number;
  losses: number;
  win_rate: number;
  total_pnl_pips: number;
  avg_win_pips: number;
  avg_loss_pips: number;
  best_trade_pips: number;
  worst_trade_pips: number;
  max_consecutive_wins: number;
  max_consecutive_losses: number;
  profit_factor: number;
  expectancy: number;
  updated_at: string;
}

export interface StreamHealth {
  channel: string;
  status: StreamStatus;
  uptime_seconds: number;
  cpu_percent: number;
  memory_mb: number;
  ffmpeg_fps: number;
  bitrate_kbps: number;
  dropped_frames: number;
  last_heartbeat?: number | null;
  error_message?: string | null;
}

export interface ChannelConfig {
  id: string;
  name: string;
  symbol: string;
  description: string;
  tradingview_url: string;
  color: string;
  accent: string;
  session_timezone: string;
  session_open: string;
  session_close: string;
  rtmp_url?: string;
}
