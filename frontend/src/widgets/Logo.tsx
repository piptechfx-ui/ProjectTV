import { motion } from 'framer-motion';
import { Radio } from 'lucide-react';
import { cn } from '@/lib/utils';

interface Props {
  channelName: string;
  accentColor?: string;
}

export function Logo({ channelName, accentColor = '#FF9F0F' }: Props) {
  return (
    <div className="flex items-center gap-3">
      <motion.div
        className="relative w-12 h-12 rounded-xl flex items-center justify-center"
        style={{ backgroundColor: `${accentColor}15`, border: `1px solid ${accentColor}40` }}
        animate={{ boxShadow: [`0 0 0 ${accentColor}00`, `0 0 20px ${accentColor}40`, `0 0 0 ${accentColor}00`] }}
        transition={{ duration: 2, repeat: Infinity }}
      >
        <span className="font-black text-xl" style={{ color: accentColor }}>
          TV
        </span>
      </motion.div>
      <div>
        <div className="flex items-center gap-2">
          <span className="live-dot" />
          <span className="text-xs font-bold uppercase tracking-widest text-sell">
            LIVE
          </span>
        </div>
        <div className={cn('font-black text-xl tracking-tight leading-none')}>
          {channelName}
        </div>
      </div>
    </div>
  );
}
