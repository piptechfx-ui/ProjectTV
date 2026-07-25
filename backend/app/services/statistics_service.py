from datetime import datetime
from typing import Optional
from app.models.statistics import Statistics
from app.models.trade import TradeHistoryItem, TradeStatus
from app.database.redis_client import redis_client


class StatisticsService:
    def __init__(self):
        self.stats_key = "statistics"

    async def recalculate(self, channel: str, history: list[TradeHistoryItem]) -> Statistics:
        stats = Statistics(channel=channel)

        closed = [h for h in history if h.closed_at and h.result]
        stats.total_trades = len(closed)

        wins = [h for h in closed if h.result == "WIN"]
        losses = [h for h in closed if h.result == "LOSS"]
        stats.wins = len(wins)
        stats.losses = len(losses)

        if stats.total_trades > 0:
            stats.win_rate = round((stats.wins / stats.total_trades) * 100, 2)

        win_pnls = [h.pnl_pips for h in wins if h.pnl_pips is not None]
        loss_pnls = [abs(h.pnl_pips) for h in losses if h.pnl_pips is not None]

        if win_pnls:
            stats.total_pnl_pips += sum(win_pnls)
            stats.avg_win_pips = round(sum(win_pnls) / len(win_pnls), 2)
            stats.best_trade_pips = max(win_pnls)

        if loss_pnls:
            stats.total_pnl_pips -= sum(loss_pnls)
            stats.avg_loss_pips = round(sum(loss_pnls) / len(loss_pnls), 2)
            stats.worst_trade_pips = -max(loss_pnls)

        stats.max_consecutive_wins = self._max_consecutive(closed, "WIN")
        stats.max_consecutive_losses = self._max_consecutive(closed, "LOSS")

        if loss_pnls and sum(loss_pnls) > 0:
            stats.profit_factor = round(sum(win_pnls) / sum(loss_pnls), 2)

        if stats.total_trades > 0:
            win_rate = stats.wins / stats.total_trades
            loss_rate = stats.losses / stats.total_trades
            avg_win = stats.avg_win_pips if win_rate > 0 else 0
            avg_loss = stats.avg_loss_pips if loss_rate > 0 else 0
            stats.expectancy = round(
                (win_rate * avg_win) - (loss_rate * avg_loss), 2
            )

        stats.updated_at = datetime.utcnow()
        await redis_client.set(f"{self.stats_key}:{channel}", stats.model_dump())
        return stats

    def _max_consecutive(self, history: list[TradeHistoryItem], target: str) -> int:
        max_streak = 0
        current_streak = 0
        for item in history:
            if item.result == target:
                current_streak += 1
                max_streak = max(max_streak, current_streak)
            else:
                current_streak = 0
        return max_streak

    async def get(self, channel: str) -> Optional[Statistics]:
        data = await redis_client.get(f"{self.stats_key}:{channel}")
        return Statistics(**data) if data else Statistics(channel=channel)


statistics_service = StatisticsService()
