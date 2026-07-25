import { useState, useEffect } from 'react';
import { Newspaper } from 'lucide-react';

interface NewsItem {
  time: string;
  title: string;
  impact: 'high' | 'medium' | 'low';
  currency: string;
}

const SAMPLE: NewsItem[] = [
  { time: '08:30', title: 'US Core PCE Price Index m/m', impact: 'high', currency: 'USD' },
  { time: '10:00', title: 'FOMC Statement', impact: 'high', currency: 'USD' },
  { time: '12:00', title: 'ECB Press Conference', impact: 'high', currency: 'EUR' },
  { time: '14:30', title: 'Crude Oil Inventories', impact: 'medium', currency: 'USD' },
  { time: '19:00', title: 'BoJ Monetary Policy', impact: 'medium', currency: 'JPY' },
  { time: '21:30', title: 'Australian Employment Change', impact: 'medium', currency: 'AUD' },
];

export function NewsCountdown() {
  const [now, setNow] = useState(() => new Date());
  useEffect(() => {
    const id = setInterval(() => setNow(new Date()), 1000 * 15);
    return () => clearInterval(id);
  }, []);

  return (
    <div className="tv-panel">
      <div className="tv-panel-header">
        <span className="tv-label flex items-center gap-2">
          <Newspaper className="w-3 h-3 text-blue-400" />
          Upcoming News
        </span>
      </div>
      <div className="overflow-hidden">
        <div className="flex animate-ticker whitespace-nowrap py-3 px-4">
          {[...SAMPLE, ...SAMPLE].map((n, idx) => (
            <span key={idx} className="inline-flex items-center gap-2 px-4 text-sm">
              <span className="font-mono text-xs text-tv-muted">{n.time}</span>
              <span
                className={
                  n.impact === 'high'
                    ? 'text-sell font-bold'
                    : n.impact === 'medium'
                      ? 'text-gold-400 font-semibold'
                      : 'text-tv-muted'
                }
              >
                {n.currency}
              </span>
              <span className="text-tv-text">{n.title}</span>
              <span className="text-tv-border mx-2">|</span>
            </span>
          ))}
        </div>
      </div>
    </div>
  );
}
