import { useTradingStore } from '@/store/useTradingStore';
import { BarChart3, ArrowUpRight, ArrowDownRight, Flame, TrendingUp, TrendingDown } from 'lucide-react';
import { channelConfigs } from '@/store/useTradingStore';
import { formatPrice } from '@/lib/utils';

export function Statistics() {
  const { statistics, channel } = useTradingStore();
  const config = channelConfigs[channel];
  const s = statistics;
  const color = config?.color || '#FF9F0F';

  return (
    <div className="tv-panel">
      <div className="tv-panel-header">
        <span className="tv-label flex items-center gap-2">
          <BarChart3 className="w-3 h-3" style={{ color }} />
          Performance
        </span>
        <span className="text-xs text-tv-muted font-mono">{config?.name}</span>
      </div>
      <div className="p-4 grid grid-cols-2 gap-3">
        <StatRow
          icon={<TrendingUp className="w-3.5 h-3.5" />}
          label="Total P&L"
          value={`${s?.total_pnl_pips ?? 0 > 0 ? '+' : ''}${formatPrice(s?.total_pnl_pips ?? 0, 1)} pips`}
          color={(s?.total_pnl_pips ?? 0) >= 0 ? '#10B981' : '#EF4444'}
        />
        <StatRow
          icon={<ArrowUpRight className="w-3.5 h-3.5" />}
          label="Avg Win"
          value={`+${formatPrice(s?.avg_win_pips ?? 0, 1)}`}
          color="#10B981"
        />
        <StatRow
          icon={<ArrowDownRight className="w-3.5 h-3.5" />}
          label="Avg Loss"
          value={`-${formatPrice(s?.avg_loss_pips ?? 0, 1)}`}
          color="#EF4444"
        />
        <StatRow
          icon={<Flame className="w-3.5 h-3.5" />}
          label="Profit Factor"
          value={formatPrice(s?.profit_factor ?? 0, 2)}
          color={(s?.profit_factor ?? 0) >= 1 ? '#10B981' : color}
        />
        <StatRow
          icon={<TrendingUp className="w-3.5 h-3.5" />}
          label="Best Trade"
          value={`+${formatPrice(s?.best_trade_pips ?? 0, 1)}`}
          color="#10B981"
        />
        <StatRow
          icon={<TrendingDown className="w-3.5 h-3.5" />}
          label="Worst Trade"
          value={`${formatPrice(s?.worst_trade_pips ?? 0, 1)}`}
          color="#EF4444"
        />
      </div>
    </div>
  );
}

function StatRow({
  icon,
  label,
  value,
  color,
}: {
  icon: React.ReactNode;
  label: string;
  value: string;
  color?: string;
}) {
  return (
    <div className="p-3 rounded-lg bg-tv-bg/50 border border-tv-border/50">
      <div className="flex items-center gap-1.5 text-xs text-tv-muted">
        <span style={{ color }}>{icon}</span>
        {label}
      </div>
      <div className="font-mono font-bold mt-1" style={{ color }}>
        {value}
      </div>
    </div>
  );
}
