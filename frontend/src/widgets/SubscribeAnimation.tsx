import { motion } from 'framer-motion';
import { Bell, BellRing } from 'lucide-react';
import { useState } from 'react';
import { useTradingStore, channelConfigs } from '@/store/useTradingStore';

export function SubscribeAnimation() {
  const [hovered, setHovered] = useState(false);
  const { channel } = useTradingStore();
  const config = channelConfigs[channel];
  const color = config?.color || '#FF9F0F';

  return (
    <motion.div
      className="tv-panel p-4 cursor-pointer select-none"
      onMouseEnter={() => setHovered(true)}
      onMouseLeave={() => setHovered(false)}
      whileHover={{ scale: 1.02 }}
      whileTap={{ scale: 0.98 }}
    >
      <div className="flex items-center gap-4">
        <motion.div
          className="w-14 h-14 rounded-xl flex items-center justify-center"
          style={{ backgroundColor: `${color}15`, border: `1px solid ${color}50` }}
          animate={{
            boxShadow: hovered
              ? `0 0 40px ${color}50`
              : `0 0 0 ${color}00`,
          }}
        >
          <motion.div
            animate={hovered ? { rotate: [0, -20, 20, -10, 10, 0] } : {}}
            transition={{ duration: 0.6 }}
          >
            {hovered ? (
              <BellRing className="w-7 h-7" style={{ color }} />
            ) : (
              <Bell className="w-7 h-7" style={{ color }} />
            )}
          </motion.div>
        </motion.div>
        <div className="flex-1">
          <div className="font-bold text-lg">Turn on Notifications</div>
          <div className="text-xs text-tv-muted mt-0.5">
            Never miss a signal. Subscribe now.
          </div>
        </div>
        <motion.div
          className="px-4 py-2 rounded-lg font-bold text-sm text-white"
          style={{ backgroundColor: color }}
          animate={{ y: hovered ? -1 : 0 }}
        >
          SUBSCRIBE
        </motion.div>
      </div>

      <div className="flex gap-1.5 mt-4 justify-center">
        {[0, 1, 2, 3, 4].map((i) => (
          <motion.div
            key={i}
            className="w-1 h-1 rounded-full"
            style={{ backgroundColor: color }}
            animate={{
              opacity: hovered ? [0.2, 1, 0.2] : 0.3,
            }}
            transition={{
              duration: 1,
              repeat: Infinity,
              delay: hovered ? i * 0.12 : 0,
            }}
          />
        ))}
      </div>
    </motion.div>
  );
}
