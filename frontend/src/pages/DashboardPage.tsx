import { useTradingStore, channelConfigs } from '@/store/useTradingStore';
import {
  LiveSignal,
  WinRate,
  CurrentTrade,
  SessionTimer,
  Statistics,
  TradeHistory,
  QRCode,
  SubscribeAnimation,
  NewsCountdown,
} from '@/widgets';
import { MonitorPlay } from 'lucide-react';

export function DashboardPage() {
  const { channel } = useTradingStore();
  const config = channelConfigs[channel];

  return (
    <div className="space-y-4">
      <NewsCountdown />
      <div className="grid grid-cols-1 xl:grid-cols-12 gap-4">
        <section className="xl:col-span-7 space-y-4">
          <div className="tv-panel overflow-hidden" style={{ borderColor: `${config?.color}40` }}>
            <div
              className="tv-panel-header"
              style={{ borderBottomColor: `${config?.color}30`, background: `linear-gradient(90deg, ${config?.color}10, transparent)` }}
            >
              <span className="tv-label flex items-center gap-2">
                <MonitorPlay className="w-3 h-3" style={{ color: config?.color }} />
                TradingView Live Chart
              </span>
              <span className="text-xs font-mono text-tv-muted">{config?.symbol}</span>
            </div>
            <div className="aspect-[16/9] bg-tv-bg border-t border-tv-border relative overflow-hidden">
              <div className="absolute inset-0 flex flex-col items-center justify-center text-tv-muted">
                <div
                  className="w-16 h-16 rounded-xl flex items-center justify-center mb-3"
                  style={{
                    backgroundColor: `${config?.color}10`,
                    border: `1px dashed ${config?.color}40`,
                  }}
                >
                  <MonitorPlay className="w-8 h-8" style={{ color: config?.color }} />
                </div>
                <div className="font-bold text-lg text-tv-text">
                  {config?.description}
                </div>
                <div className="text-xs mt-1 max-w-md text-center px-6">
                  Headless Chrome loads TradingView in Oracle Cloud and streams here via FFmpeg.
                  Configure <code className="font-mono text-[11px] px-1 rounded bg-tv-panel">TRADINGVIEW_URL</code> in the stream container.
                </div>
              </div>
              <ChartDecor />
            </div>
          </div>
          <Statistics />
          <TradeHistory />
        </section>

        <aside className="xl:col-span-5 space-y-4">
          <div className="grid grid-cols-2 gap-4">
            <LiveSignal />
            <CurrentTrade />
          </div>
          <div className="grid grid-cols-2 gap-4">
            <WinRate />
            <SessionTimer />
          </div>
          <div className="grid grid-cols-2 gap-4">
            <QRCode />
            <SubscribeAnimation />
          </div>
        </aside>
      </div>
    </div>
  );
}

function ChartDecor() {
  return (
    <svg className="absolute inset-0 w-full h-full opacity-30 pointer-events-none" viewBox="0 0 800 450" preserveAspectRatio="none">
      <defs>
        <linearGradient id="chartGrad" x1="0" y1="0" x2="1" y2="0">
          <stop offset="0%" stopColor="#10B981" stopOpacity="0.1" />
          <stop offset="50%" stopColor="#FF9F0F" stopOpacity="0.15" />
          <stop offset="100%" stopColor="#EF4444" stopOpacity="0.1" />
        </linearGradient>
      </defs>
      <polyline
        fill="url(#chartGrad)"
        stroke="#FF9F0F"
        strokeWidth="1.5"
        points="0,350 50,320 100,340 150,280 200,300 250,240 300,260 350,200 400,230 450,170 500,210 550,150 600,190 650,130 700,170 750,110 800,150 800,450 0,450"
      />
      <polyline
        fill="none"
        stroke="#787B86"
        strokeWidth="0.5"
        strokeDasharray="4 6"
        points="0,225 800,225"
      />
    </svg>
  );
}
