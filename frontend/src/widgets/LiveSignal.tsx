import { motion } from 'framer-motion';
import { TrendingUp, TrendingDown, Radio } from 'lucide-react';
import { cn, formatPrice, formatTime } from '@/lib/utils';
import type { TradeSignal } from '@/types';
import { useTradingStore } from '@/store/useTradingStore';
import { channelConfigs } from '@/store/useTradingStore';

export function LiveSignal() {
  const { activeSignals, channel } = useTradingStore();
  const latest = activeSignals[0];
  const config = channelConfigs[channel];

  return (
    <div className="tv-panel overflow-hidden">
      <div
        className="tv-panel-header"
        style={{ borderBottomColor: `${config?.color}40` }}
      >
        <span className="tv-label flex items-center gap-2">
          <Radio className="w-3 h-3 text-sell animate-pulse" />
          Live Signal
        </span>
        {latest && (
          <span className="font-mono text-xs text-tv-muted">
            {formatTime(latest.timestamp)} UTC
          </span>
        )}
      </div>
      <div className="p-5">
        {!latest ? (
          <div className="text-center py-6 text-tv-muted">
            <div className="text-sm">Waiting for next signal...</div>
            <div className="text-xs mt-1">Pine Script alerts arrive here</div>
          </div>
        ) : (
          <SignalCard signal={latest} color={config?.color || '#FF9F0F'} />
        )}
      </div>
    </div>
  );
}

function SignalCard({ signal, color }: { signal: TradeSignal; color: string }) {
  const isBuy = signal.direction === 'BUY';

  return (
    <motion.div
      initial={{ opacity: 0, scale: 0.95, y: 10 }}
      animate={{ opacity: 1, scale: 1, y: 0 }}
      className="space-y-4"
      key={signal.id}
    >
      <div className="flex items-center justify-between">
        <div className="flex items-center gap-3">
          {isBuy ? (
            <div className="buy-badge text-sm">
              <TrendingUp className="w-4 h-4 mr-1" /> BUY
            </div>
          ) : (
            <div className="sell-badge text-sm">
              <TrendingDown className="w-4 h-4 mr-1" /> SELL
            </div>
          )}
          <div>
            <div className="font-bold text-lg">{signal.symbol}</div>
            <div className="text-xs text-tv-muted">{signal.timeframe}</div>
          </div>
        </div>
        {signal.rr && (
          <div
            className="px-3 py-1 rounded-md border font-mono text-sm font-bold"
            style={{ borderColor: `${color}50`, color }}
          >
            1:{signal.rr} RR
          </div>
        )}
      </div>

      <div className="grid grid-cols-2 gap-3">
        <div className="space-y-1">
          <span className="tv-label">Entry</span>
          <div className="tv-value text-white">{formatPrice(signal.entry)}</div>
        </div>
        {signal.sl && (
          <div className="space-y-1">
            <span className="tv-label">Stop Loss</span>
            <div className="tv-value text-sell">{formatPrice(signal.sl)}</div>
          </div>
        )}
        {signal.tp1 && (
          <Level label="TP1" value={signal.tp1} hit={signal.status === 'TP1_HIT' || signal.status === 'TP_HIT'} />
        )}
        {signal.tp2 && (
          <Level label="TP2" value={signal.tp2} hit={signal.status === 'TP2_HIT' || signal.status === 'TP_HIT'} />
        )}
        {signal.tp3 && (
          <Level label="TP3" value={signal.tp3} hit={signal.status === 'TP3_HIT' || signal.status === 'TP_HIT'} />
        )}
      </div>

      {signal.comment && (
        <div
          className="text-xs p-2 rounded border"
          style={{ borderColor: `${color}30`, backgroundColor: `${color}08` }}
        >
          <span className="text-tv-muted">Note: </span>
          <span className="text-tv-text">{signal.comment}</span>
        </div>
      )}
    </motion.div>
  );
}

function Level({ label, value, hit }: { label: string; value: number; hit: boolean }) {
  return (
    <div className="space-y-1">
      <span className="tv-label flex items-center gap-1">
        {label} {hit && <span className="text-buy">✓</span>}
      </span>
      <div className={cn('tv-value', hit ? 'text-buy' : 'text-gold-400')}>
        {formatPrice(value)}
      </div>
    </div>
  );
}
