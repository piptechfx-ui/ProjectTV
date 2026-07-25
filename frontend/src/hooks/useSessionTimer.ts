import { useEffect, useState } from 'react';

interface SessionTimerReturn {
  isOpen: boolean;
  formatted: string;
  secondsRemaining: number;
  nextEvent: 'open' | 'close' | null;
  label: string;
}

function parseTime(t: string): { h: number; m: number } {
  const [h, m] = t.split(':').map(Number);
  return { h, m };
}

export function useSessionTimer(openStr: string, closeStr: string, tz = 'America/New_York'): SessionTimerReturn {
  const [now, setNow] = useState(() => Date.now());

  useEffect(() => {
    const id = setInterval(() => setNow(Date.now()), 1000);
    return () => clearInterval(id);
  }, []);

  const nowDate = new Date(now);
  const openParts = parseTime(openStr);
  const closeParts = parseTime(closeStr);

  const fmt = new Intl.DateTimeFormat('en-US', {
    timeZone: tz,
    hour: 'numeric',
    minute: 'numeric',
    second: 'numeric',
    hour12: false,
  });

  const parts = fmt.formatToParts(nowDate);
  const get = (t: string) => Number(parts.find((p) => p.type === t)?.value || '0');
  const curH = get('hour');
  const curM = get('minute');
  const curS = get('second');

  const curSecs = curH * 3600 + curM * 60 + curS;
  const openSecs = openParts.h * 3600 + openParts.m * 60;
  const closeSecs = closeParts.h * 3600 + closeParts.m * 60;

  let isOpen: boolean;
  let secondsRemaining: number;
  let nextEvent: 'open' | 'close' | null;

  if (openSecs <= closeSecs) {
    isOpen = curSecs >= openSecs && curSecs < closeSecs;
    if (isOpen) {
      secondsRemaining = closeSecs - curSecs;
      nextEvent = 'close';
    } else if (curSecs < openSecs) {
      secondsRemaining = openSecs - curSecs;
      nextEvent = 'open';
    } else {
      secondsRemaining = 86400 - curSecs + openSecs;
      nextEvent = 'open';
    }
  } else {
    isOpen = curSecs >= openSecs || curSecs < closeSecs;
    if (isOpen) {
      secondsRemaining = curSecs < closeSecs ? closeSecs - curSecs : 86400 - curSecs + closeSecs;
      nextEvent = 'close';
    } else {
      secondsRemaining = openSecs - curSecs;
      nextEvent = 'open';
    }
  }

  const h = Math.floor(secondsRemaining / 3600);
  const m = Math.floor((secondsRemaining % 3600) / 60);
  const s = secondsRemaining % 60;
  const formatted = `${String(h).padStart(2, '0')}:${String(m).padStart(2, '0')}:${String(s).padStart(2, '0')}`;
  const label = isOpen ? 'Session closes in' : 'Session opens in';

  return { isOpen, formatted, secondsRemaining, nextEvent, label };
}
