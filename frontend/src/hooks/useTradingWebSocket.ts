import { useEffect, useCallback, useRef } from 'react';
import useWebSocket, { ReadyState } from 'react-use-websocket';
import { useTradingStore } from '@/store/useTradingStore';
import type { TradeSignal, Statistics, StreamHealth, TradeHistoryItem } from '@/types';

interface WSMessage {
  type: string;
  data: any;
}

export function useTradingWebSocket() {
  const {
    channel,
    setWsConnected,
    setActiveSignals,
    addSignal,
    updateSignal,
    setHistory,
    setStatistics,
    setStreamHealth,
  } = useTradingStore();

  const wsUrl = `${import.meta.env.VITE_WS_URL || 'ws://localhost:8000'}/api/ws?channel=${channel}`;
  const initialized = useRef(false);

  const { lastMessage, readyState, sendJsonMessage } = useWebSocket(wsUrl, {
    reconnectAttempts: 9999,
    reconnectInterval: 3000,
    shouldReconnect: () => true,
    onOpen: () => setWsConnected(true),
    onClose: () => setWsConnected(false),
    onError: () => setWsConnected(false),
  });

  useEffect(() => {
    setWsConnected(readyState === ReadyState.OPEN);
  }, [readyState, setWsConnected]);

  useEffect(() => {
    if (!lastMessage) return;
    try {
      const msg: WSMessage = JSON.parse(lastMessage.data);
      handleMessage(msg);
    } catch (e) {
      console.error('Failed to parse WS message', e);
    }
  }, [lastMessage]);

  const handleMessage = useCallback((msg: WSMessage) => {
    switch (msg.type) {
      case 'initial_state': {
        if (msg.data.active_signals) {
          setActiveSignals(msg.data.active_signals as TradeSignal[]);
        }
        if (msg.data.history) {
          setHistory(msg.data.history as TradeHistoryItem[]);
        }
        if (msg.data.statistics) {
          setStatistics(msg.data.statistics as Statistics);
        }
        if (msg.data.stream_health) {
          setStreamHealth(msg.data.stream_health as StreamHealth);
        }
        break;
      }
      case 'new_signal': {
        addSignal(msg.data as TradeSignal);
        break;
      }
      case 'signal_updated': {
        updateSignal(msg.data as TradeSignal);
        break;
      }
      case 'statistics_updated': {
        setStatistics(msg.data as Statistics);
        break;
      }
      case 'stream_health': {
        setStreamHealth(msg.data as StreamHealth);
        break;
      }
    }
  }, [addSignal, updateSignal, setActiveSignals, setHistory, setStatistics, setStreamHealth]);

  const ping = useCallback(() => {
    if (readyState === ReadyState.OPEN) {
      sendJsonMessage({ type: 'ping', ts: Date.now() });
    }
  }, [readyState, sendJsonMessage]);

  useEffect(() => {
    const id = setInterval(ping, 25000);
    return () => clearInterval(id);
  }, [ping]);

  return {
    connected: readyState === ReadyState.OPEN,
    readyState,
  };
}
