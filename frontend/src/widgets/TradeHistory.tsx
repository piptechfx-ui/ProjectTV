import { motion, AnimatePresence } from 'framer-motion';
import { History, CheckCircle, XCircle, Target } from 'lucide-react';
import { useTradingStore, channelConfigs } from '@/store/useTradingStore';
import { formatTime, formatPrice } from '@/lib/utils';

export function TradeHistory() {
  const { history, channel } = useTradingStore();
  const config = channelConfigs[channel];
  const color = config?.color || '#FF9F0F';
  const items = history.slice(0, 10);

  return (
    <div className="tv-panel flex flex-col max-h-[440px]">
      <div className="tv-panel-header shrink-0">
        <span className="tv-label flex items-center gap-2">
          <History className="w-3 h-3" style={{ color }} />
          Signal History
        </span>
        <span className="text-xs text-tv-muted">{history.length} total</span>
      </div>
      <div className="overflow-y-auto divide-y divide-tv-border/50">
        <AnimatePresence initial={false}>
          {items.length === 0 && (
            <div className="p-6 text-center text-sm text-tv-muted">
              No trades yet
            </div>
          )}
          {items.map((item) => (
            <motion.div
              key={item.signal_id}
              initial={{ opacity: 0, y: -8 }}
              animate={{ opacity: 1, y: 0 }}
              exit={{ opacity: 0, height: 0 }}
              transition={{ duration: 0.25 }}
              className="p-3 flex items-center gap-3 hover:bg-white/[0.02]"
            >
              <div className="text-xs text-tv-muted font-mono w-12 shrink-0">
                {formatTime(item.opened_at)}
              </div>
              <div
                className={`shrink-0 w-14 text-center text-xs font-bold py-1 rounded ${
                  item.direction === 'BUY'
                    ? 'bg-buy/10 text-buy border border-buy/30'
                    : 'bg-sell/10 text-sell border border-sell/30'
                }`}
              >
                {item.direction}
              </div>
              <div className="flex-1 min-w-0">
                <div className="text-sm font-mono font-semibold">
                  Entry {formatPrice(item.entry)}
                </div>
                <div className="text-xs text-tv-muted flex items-center gap-3 mt-0.5">
                  {item.exit_price && <span>Exit {formatPrice(item.exit_price)}</span>}
                  {item.pnl_pips !== null && item.pnl_pips !== undefined && (
                    <span className={item.pnl_pips >= 0 ? 'text-buy' : 'text-sell'}>
                      {item.pnl_pips >= 0 ? '+' : ''}
                      {formatPrice(item.pnl_pips, 1)} pips
                    </span>
                  )}
                </div>
              </div>
              <div className="shrink-0">
                {item.result === 'WIN' ? (
                  <CheckCircle className="w-5 h-5 text-buy" />
                ) : item.result === 'LOSS' ? (
                  <XCircle className="w-5 h-5 text-sell" />
                ) : (
                  <Target className="w-5 h-5 text-tv-muted" />
                )}
              </div>
            </motion.div>
          ))}
        </AnimatePresence>
      </div>
    </div>
  );
}
