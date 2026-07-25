import { motion } from 'framer-motion';
import { useTradingStore } from '@/store/useTradingStore';
import { Trophy } from 'lucide-react';
import { channelConfigs } from '@/store/useTradingStore';

export function WinRate() {
  const { statistics, channel } = useTradingStore();
  const config = channelConfigs[channel];
  const wr = statistics?.win_rate ?? 0;
  const color = config?.color || '#FF9F0F';
  const circumference = 2 * Math.PI * 38;
  const offset = circumference - (wr / 100) * circumference;

  return (
    <div className="stat-card">
      <span className="tv-label flex items-center gap-2">
        <Trophy className="w-3 h-3" style={{ color }} />
        Win Rate
      </span>
      <div className="flex items-center gap-4 mt-2">
        <div className="relative w-24 h-24 shrink-0">
          <svg className="w-24 h-24 -rotate-90" viewBox="0 0 88 88">
            <circle cx="44" cy="44" r="38" className="fill-none stroke-tv-border" strokeWidth="6" />
            <motion.circle
              cx="44"
              cy="44"
              r="38"
              className="fill-none"
              strokeWidth="6"
              strokeLinecap="round"
              stroke={wr >= 50 ? '#10B981' : wr >= 40 ? color : '#EF4444'}
              strokeDasharray={circumference}
              initial={{ strokeDashoffset: circumference }}
              animate={{ strokeDashoffset: offset }}
              transition={{ duration: 1.2, ease: 'easeOut' }}
            />
          </svg>
          <div className="absolute inset-0 flex items-center justify-center">
            <span className="font-black text-2xl font-mono">{wr}%</span>
          </div>
        </div>
        <div className="space-y-1">
          <Row label="Trades" value={String(statistics?.total_trades ?? 0)} />
          <Row label="Wins" value={String(statistics?.wins ?? 0)} color="#10B981" />
          <Row label="Losses" value={String(statistics?.losses ?? 0)} color="#EF4444" />
        </div>
      </div>
    </div>
  );
}

function Row({ label, value, color }: { label: string; value: string; color?: string }) {
  return (
    <div className="flex items-center justify-between gap-4 text-sm">
      <span className="text-tv-muted">{label}</span>
      <span className="font-mono font-semibold" style={{ color: color ?? undefined }}>
        {value}
      </span>
    </div>
  );
}
