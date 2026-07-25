import { motion } from 'framer-motion';
import { Target, X } from 'lucide-react';
import { formatPrice } from '@/lib/utils';
import { useTradingStore } from '@/store/useTradingStore';
import { channelConfigs } from '@/store/useTradingStore';
import type { TradeSignal } from '@/types';

export function CurrentTrade() {
  const { activeSignals, channel } = useTradingStore();
  const config = channelConfigs[channel];
  const active = activeSignals.find(
    (s) => ['ACTIVE', 'TP1_HIT', 'TP2_HIT', 'TP3_HIT'].includes(s.status)
  );

  return (
    <div className="stat-card">
      <span className="tv-label flex items-center gap-2">
        <Target className="w-3 h-3" style={{ color: config?.color }} />
        Current Trade
      </span>

      {!active ? (
        <div className="mt-4 text-center py-3 text-tv-muted text-sm">
          No active trade
        </div>
      ) : (
        <ActiveRow signal={active} color={config?.color || '#FF9F0F'} />
      )}
    </div>
  );
}

function ActiveRow({ signal, color }: { signal: TradeSignal; color: string }) {
  const progress = progressOf(signal);
  return (
    <motion.div initial={{ opacity: 0 }} animate={{ opacity: 1 }} className="mt-3 space-y-3">
      <div className="flex items-center justify-between">
        <span className={`text-lg font-black ${signal.direction === 'BUY' ? 'text-buy' : 'text-sell'}`}>
          {signal.direction} {signal.symbol}
        </span>
        <span className="font-mono text-lg">{formatPrice(signal.entry)}</span>
      </div>
      <div>
        <div className="h-2 bg-tv-border rounded-full overflow-hidden">
          <motion.div
            className="h-full rounded-full"
            style={{
              background: `linear-gradient(90deg, ${color}, #10B981)`,
            }}
            initial={{ width: 0 }}
            animate={{ width: `${progress}%` }}
            transition={{ duration: 0.8 }}
          />
        </div>
        <div className="flex justify-between mt-1 text-xs text-tv-muted">
          {signal.sl && (
            <span className="flex items-center gap-1">
              <X className="w-3 h-3" /> {formatPrice(signal.sl)}
            </span>
          )}
          <span className="font-bold" style={{ color }}>
            {progress.toFixed(0)}%
          </span>
          {signal.tp3 && (
            <span className="flex items-center gap-1 text-buy">
              <Target className="w-3 h-3" /> {formatPrice(signal.tp3)}
            </span>
          )}
        </div>
      </div>
    </motion.div>
  );
}

function progressOf(s: TradeSignal): number {
  const entry = s.entry;
  const sl = s.sl ?? entry - (s.tp1 ? s.tp1 - entry : entry * 0.001);
  const tp = s.tp3 ?? s.tp2 ?? s.tp1 ?? entry + (entry - sl);
  const total = Math.abs(tp - sl);
  const hit = s.status === 'TP1_HIT' && s.tp1
    ? Math.abs(s.tp1 - sl)
    : s.status === 'TP2_HIT' && s.tp2
      ? Math.abs(s.tp2 - sl)
      : s.status === 'TP3_HIT' && s.tp3
        ? Math.abs(s.tp3 - sl)
        : Math.abs(entry - sl);
  if (total === 0) return 0;
  return Math.min(100, Math.max(0, (hit / total) * 100));
}
