import uuid
from datetime import datetime
from typing import Optional
from app.models.trade import TradeSignal, TradeStatus, TradeHistoryItem, TradeDirection
from app.database.redis_client import redis_client
from app.database.supabase import get_supabase
from app.services.notification_service import notification_service


class TradeService:
    def __init__(self):
        self.active_signals_key = "trades:active"
        self.history_key = "trades:history"

    async def create_signal(self, signal: TradeSignal) -> TradeSignal:
        if signal.id is None:
            signal.id = str(uuid.uuid4())
        signal.timestamp = datetime.utcnow()
        signal.status = TradeStatus.ACTIVE

        if not signal.rr and signal.tp1 and signal.sl:
            risk = abs(signal.entry - signal.sl)
            reward = abs(signal.tp1 - signal.entry)
            if risk > 0:
                signal.rr = round(reward / risk, 2)

        await redis_client.set(f"trade:{signal.id}", signal.model_dump(), ttl=86400 * 30)
        await redis_client.lpush(f"{self.active_signals_key}:{signal.channel}", signal.model_dump())

        supabase = get_supabase()
        if supabase:
            try:
                supabase.table("signals").insert(signal.model_dump()).execute()
            except Exception:
                pass

        await notification_service.send_signal_notification(signal)

        return signal

    async def get_active_signals(self, channel: str) -> list[TradeSignal]:
        data = await redis_client.lrange(f"{self.active_signals_key}:{channel}", 0, 49)
        return [TradeSignal(**item) for item in data]

    async def update_signal_status(self, signal_id: str, status: TradeStatus, price: Optional[float] = None) -> Optional[TradeSignal]:
        signal_data = await redis_client.get(f"trade:{signal_id}")
        if not signal_data:
            return None

        signal = TradeSignal(**signal_data)
        signal.status = status

        if status in [TradeStatus.TP_HIT, TradeStatus.SL_HIT, TradeStatus.CLOSED]:
            await self._move_to_history(signal, exit_price=price)

        await redis_client.set(f"trade:{signal_id}", signal.model_dump(), ttl=86400 * 30)

        supabase = get_supabase()
        if supabase:
            try:
                supabase.table("signals").update(
                    {"status": status.value}
                ).eq("id", signal_id).execute()
            except Exception:
                pass

        await notification_service.send_update_notification(signal, status)

        return signal

    async def _move_to_history(self, signal: TradeSignal, exit_price: Optional[float] = None):
        is_win = signal.status in [TradeStatus.TP_HIT, TradeStatus.TP1_HIT, TradeStatus.TP2_HIT, TradeStatus.TP3_HIT]
        pnl_pips = None
        if exit_price and signal.sl:
            pnl_pips = (exit_price - signal.entry) * (1 if signal.direction == TradeDirection.BUY else -1)

        history_item = TradeHistoryItem(
            signal_id=signal.id,
            channel=signal.channel,
            direction=signal.direction,
            entry=signal.entry,
            exit_price=exit_price,
            pnl_pips=pnl_pips,
            pnl_percent=round((pnl_pips / signal.entry) * 100, 4) if pnl_pips and signal.entry else None,
            result="WIN" if is_win else "LOSS",
            opened_at=signal.timestamp,
            closed_at=datetime.utcnow(),
        )
        await redis_client.lpush(f"{self.history_key}:{signal.channel}", history_item.model_dump())

        supabase = get_supabase()
        if supabase:
            try:
                supabase.table("trade_history").insert(history_item.model_dump()).execute()
            except Exception:
                pass

    async def get_history(self, channel: str, limit: int = 100) -> list[TradeHistoryItem]:
        data = await redis_client.lrange(f"{self.history_key}:{channel}", 0, limit - 1)
        return [TradeHistoryItem(**item) for item in data]

    async def get_signal(self, signal_id: str) -> Optional[TradeSignal]:
        data = await redis_client.get(f"trade:{signal_id}")
        return TradeSignal(**data) if data else None


trade_service = TradeService()
