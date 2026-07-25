from datetime import datetime
from enum import Enum
from pydantic import BaseModel, Field
from typing import Optional


class TradeDirection(str, Enum):
    BUY = "BUY"
    SELL = "SELL"


class TradeStatus(str, Enum):
    PENDING = "PENDING"
    ACTIVE = "ACTIVE"
    TP1_HIT = "TP1_HIT"
    TP2_HIT = "TP2_HIT"
    TP3_HIT = "TP3_HIT"
    TP_HIT = "TP_HIT"
    SL_HIT = "SL_HIT"
    CLOSED = "CLOSED"


class SignalSource(str, Enum):
    TRADINGVIEW = "TRADINGVIEW"
    MANUAL = "MANUAL"
    PINE_SCRIPT = "PINE_SCRIPT"


class TradeSignal(BaseModel):
    id: Optional[str] = None
    channel: str = Field(default="gold", description="Channel name: gold, nasdaq, forex, btc")
    direction: TradeDirection
    entry: float
    sl: Optional[float] = None
    tp1: Optional[float] = None
    tp2: Optional[float] = None
    tp3: Optional[float] = None
    rr: Optional[float] = None
    status: TradeStatus = TradeStatus.PENDING
    source: SignalSource = SignalSource.TRADINGVIEW
    symbol: str
    timeframe: str = "15m"
    comment: Optional[str] = None
    timestamp: datetime = Field(default_factory=datetime.utcnow)


class TradeUpdate(BaseModel):
    signal_id: str
    status: TradeStatus
    price: Optional[float] = None
    timestamp: datetime = Field(default_factory=datetime.utcnow)


class TradeHistoryItem(BaseModel):
    signal_id: str
    channel: str
    direction: TradeDirection
    entry: float
    exit_price: Optional[float] = None
    pnl_pips: Optional[float] = None
    pnl_percent: Optional[float] = None
    result: Optional[str] = None
    opened_at: datetime
    closed_at: Optional[datetime] = None
