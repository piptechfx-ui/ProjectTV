from datetime import datetime
from pydantic import BaseModel, Field
from typing import Optional


class Statistics(BaseModel):
    channel: str
    total_trades: int = 0
    wins: int = 0
    losses: int = 0
    win_rate: float = 0.0
    total_pnl_pips: float = 0.0
    avg_win_pips: float = 0.0
    avg_loss_pips: float = 0.0
    best_trade_pips: float = 0.0
    worst_trade_pips: float = 0.0
    max_consecutive_wins: int = 0
    max_consecutive_losses: int = 0
    profit_factor: float = 0.0
    expectancy: float = 0.0
    updated_at: datetime = Field(default_factory=datetime.utcnow)


class ChannelStats(BaseModel):
    gold: Optional[Statistics] = None
    nasdaq: Optional[Statistics] = None
    forex: Optional[Statistics] = None
    btc: Optional[Statistics] = None
