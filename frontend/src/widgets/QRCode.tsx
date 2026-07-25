import { QRCodeSVG } from 'qrcode.react';
import { useTradingStore, channelConfigs } from '@/store/useTradingStore';
import { QrCode } from 'lucide-react';

interface Props {
  value?: string;
  label?: string;
}

export function QRCode({ value, label }: Props) {
  const { channel } = useTradingStore();
  const config = channelConfigs[channel];
  const color = config?.color || '#FF9F0F';
  const url = value || window.location.href;

  return (
    <div className="stat-card items-center text-center">
      <span className="tv-label flex items-center gap-2 self-start">
        <QrCode className="w-3 h-3" style={{ color }} />
        {label || 'Scan to Watch'}
      </span>
      <div className="mt-3 bg-white p-3 rounded-lg inline-flex">
        <QRCodeSVG value={url} size={110} fgColor="#0B0E11" />
      </div>
      <div className="mt-2 text-xs text-tv-muted truncate max-w-[160px]">
        {typeof window !== 'undefined' && window.location.host}
      </div>
    </div>
  );
}
