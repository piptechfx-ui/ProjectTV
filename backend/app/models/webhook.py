from pydantic import BaseModel
from typing import Optional


class TradingViewWebhook(BaseModel):
    secret: Optional[str] = None
    channel: str = "gold"
    symbol: str
    direction: str
    entry: float
    sl: Optional[float] = None
    tp1: Optional[float] = None
    tp2: Optional[float] = None
    tp3: Optional[float] = None
    rr: Optional[float] = None
    timeframe: str = "15m"
    comment: Optional[str] = None
    strategy: Optional[str] = None
