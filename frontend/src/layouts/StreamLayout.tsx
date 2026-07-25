import { Outlet } from 'react-router-dom';
import { Wifi, WifiOff, Cpu, Activity } from 'lucide-react';
import { useTradingStore, channelConfigs } from '@/store/useTradingStore';
import { Logo } from '@/widgets';
import { useTradingWebSocket } from '@/hooks/useTradingWebSocket';
import { cn, formatDuration } from '@/lib/utils';

export function StreamLayout() {
  const { channel, wsConnected, streamHealth } = useTradingStore();
  useTradingWebSocket();
  const config = channelConfigs[channel];

  return (
    <div className="min-h-screen grid-bg">
      <header
        className="sticky top-0 z-40 backdrop-blur-md bg-tv-bg/80 border-b border-tv-border"
        style={{ borderBottomColor: `${config?.color}30` }}
      >
        <div className="px-6 py-3 flex items-center justify-between">
          <div className="flex items-center gap-6">
            <Logo channelName={`LIVE ${config?.name || channel.toUpperCase()}`} accentColor={config?.color} />
            <div className="hidden md:flex items-center gap-4">
              {Object.values(channelConfigs).map((c) => (
                <button
                  key={c.id}
                  onClick={() => useTradingStore.getState().setChannel(c.id)}
                  className={cn(
                    'px-3 py-1.5 rounded-md text-xs font-bold uppercase tracking-wider transition-all border',
                    channel === c.id
                      ? 'text-white border-transparent'
                      : 'text-tv-muted hover:text-tv-text border-transparent hover:border-tv-border'
                  )}
                  style={channel === c.id ? { backgroundColor: c.color } : {}}
                >
                  {c.name}
                </button>
              ))}
            </div>
          </div>
          <div className="flex items-center gap-4">
            {streamHealth && (
              <div className="hidden lg:flex items-center gap-4 text-xs">
                <Stat label="FPS" value={String(streamHealth.ffmpeg_fps.toFixed(0))} />
                <Stat label="Uptime" value={formatDuration(streamHealth.uptime_seconds)} />
                <Stat label="CPU" value={`${streamHealth.cpu_percent.toFixed(0)}%`} />
                <StatusPill status={streamHealth.status} />
              </div>
            )}
            <div className="flex items-center gap-2 text-sm" title={wsConnected ? 'WebSocket connected' : 'WebSocket disconnected'}>
              {wsConnected ? (
                <Wifi className="w-4 h-4 text-buy" />
              ) : (
                <WifiOff className="w-4 h-4 text-sell animate-pulse" />
              )}
            </div>
            <Activity className="w-4 h-4 text-tv-muted" />
            <Cpu className="w-4 h-4 text-tv-muted" />
          </div>
        </div>
      </header>
      <main className="p-4 lg:p-6 max-w-[1800px] mx-auto">
        <Outlet />
      </main>
      <footer className="text-center text-xs text-tv-muted py-4 border-t border-tv-border/50 mt-8">
        TradingTV © 2025 — Open Source Live Trading Platform
      </footer>
    </div>
  );
}

function Stat({ label, value }: { label: string; value: string }) {
  return (
    <div className="flex items-center gap-1.5">
      <span className="text-tv-muted">{label}</span>
      <span className="font-mono font-semibold text-tv-text">{value}</span>
    </div>
  );
}

function StatusPill({ status }: { status: string }) {
  const styles: Record<string, string> = {
    STREAMING: 'bg-buy/15 text-buy border-buy/40',
    CONNECTING: 'bg-gold-500/15 text-gold-400 border-gold-500/40',
    RESTARTING: 'bg-gold-500/15 text-gold-400 border-gold-500/40',
    OFFLINE: 'bg-tv-border/50 text-tv-muted border-tv-border',
    ERROR: 'bg-sell/15 text-sell border-sell/40',
  };
  return (
    <span className={cn('px-2 py-0.5 rounded text-xs font-bold border uppercase tracking-wider', styles[status] || styles.OFFLINE)}>
      {status}
    </span>
  );
}
