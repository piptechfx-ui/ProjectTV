import { create } from 'zustand';
import type { TradeSignal, TradeHistoryItem, Statistics, StreamHealth, ChannelConfig } from '@/types';

interface TradingState {
  channel: string;
  setChannel: (ch: string) => void;

  activeSignals: TradeSignal[];
  setActiveSignals: (s: TradeSignal[]) => void;
  addSignal: (s: TradeSignal) => void;
  updateSignal: (s: TradeSignal) => void;

  history: TradeHistoryItem[];
  setHistory: (h: TradeHistoryItem[]) => void;

  statistics: Statistics | null;
  setStatistics: (s: Statistics) => void;

  streamHealth: StreamHealth | null;
  setStreamHealth: (h: StreamHealth) => void;

  wsConnected: boolean;
  setWsConnected: (v: boolean) => void;

  lastUpdate: number;
}

export const useTradingStore = create<TradingState>((set) => ({
  channel: import.meta.env.VITE_DEFAULT_CHANNEL || 'gold',
  setChannel: (channel) => set({ channel }),

  activeSignals: [],
  setActiveSignals: (activeSignals) => set({ activeSignals, lastUpdate: Date.now() }),
  addSignal: (signal) =>
    set((state) => ({
      activeSignals: [signal, ...state.activeSignals].slice(0, 20),
      lastUpdate: Date.now(),
    })),
  updateSignal: (signal) =>
    set((state) => ({
      activeSignals: state.activeSignals.map((s) =>
        s.id === signal.id ? signal : s
      ),
      lastUpdate: Date.now(),
    })),

  history: [],
  setHistory: (history) => set({ history, lastUpdate: Date.now() }),

  statistics: null,
  setStatistics: (statistics) => set({ statistics, lastUpdate: Date.now() }),

  streamHealth: null,
  setStreamHealth: (streamHealth) => set({ streamHealth }),

  wsConnected: false,
  setWsConnected: (wsConnected) => set({ wsConnected }),

  lastUpdate: 0,
}));

export const channelConfigs: Record<string, ChannelConfig> = {
  gold: {
    id: 'gold',
    name: 'GOLD',
    symbol: 'XAUUSD',
    description: 'Live Gold Signals',
    tradingview_url: 'https://www.tradingview.com/chart/',
    color: '#FF9F0F',
    accent: 'gold',
    session_timezone: 'America/New_York',
    session_open: '18:00',
    session_close: '17:00',
  },
  nasdaq: {
    id: 'nasdaq',
    name: 'NASDAQ',
    symbol: 'NAS100',
    description: 'Live NASDAQ 100 Signals',
    tradingview_url: 'https://www.tradingview.com/chart/',
    color: '#3B82F6',
    accent: 'blue',
    session_timezone: 'America/New_York',
    session_open: '09:30',
    session_close: '16:00',
  },
  forex: {
    id: 'forex',
    name: 'FOREX',
    symbol: 'EURUSD',
    description: 'Live Forex Majors Signals',
    tradingview_url: 'https://www.tradingview.com/chart/',
    color: '#10B981',
    accent: 'emerald',
    session_timezone: 'Europe/London',
    session_open: '08:00',
    session_close: '17:00',
  },
  btc: {
    id: 'btc',
    name: 'BTC',
    symbol: 'BTCUSD',
    description: 'Live Bitcoin Signals',
    tradingview_url: 'https://www.tradingview.com/chart/',
    color: '#F7931A',
    accent: 'orange',
    session_timezone: 'UTC',
    session_open: '00:00',
    session_close: '23:59',
  },
};
