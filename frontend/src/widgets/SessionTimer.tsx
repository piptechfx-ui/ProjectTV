import { Clock, DoorOpen, DoorClosed } from 'lucide-react';
import { useSessionTimer } from '@/hooks/useSessionTimer';
import { useTradingStore, channelConfigs } from '@/store/useTradingStore';
import { cn } from '@/lib/utils';

export function SessionTimer() {
  const { channel } = useTradingStore();
  const config = channelConfigs[channel];
  const timer = useSessionTimer(
    config?.session_open || '09:30',
    config?.session_close || '16:00',
    config?.session_timezone
  );
  const color = config?.color || '#FF9F0F';

  return (
    <div className="stat-card">
      <span className="tv-label flex items-center gap-2">
        <Clock className="w-3 h-3" style={{ color }} />
        Session
      </span>
      <div className="mt-3 space-y-2">
        <div className="flex items-center justify-between">
          <span className={cn(
            'inline-flex items-center gap-1.5 text-xs font-bold uppercase tracking-wider',
            timer.isOpen ? 'text-buy' : 'text-sell'
          )}>
            {timer.isOpen ? <DoorOpen className="w-3.5 h-3.5" /> : <DoorClosed className="w-3.5 h-3.5" />}
            {timer.isOpen ? 'Market Open' : 'Market Closed'}
          </span>
          <span
            className={cn(
              'px-2 py-0.5 rounded text-xs font-mono font-bold',
              timer.secondsRemaining < 600 && timer.isOpen
                ? 'bg-sell/15 text-sell animate-pulse'
                : 'bg-tv-border text-tv-text'
            )}
          >
            {timer.formatted}
          </span>
        </div>
        <div className="text-xs text-tv-muted">
          {timer.label}
        </div>
      </div>
    </div>
  );
}
