import logging

from fastapi import APIRouter, HTTPException, Depends
from fastapi_limiter.depends import RateLimiter

from app.config import settings
from app.models.trade import TradeDirection, SignalSource, TradeSignal
from app.models.webhook import TradingViewWebhook
from app.services.statistics_service import statistics_service
from app.services.trade_service import trade_service
from app.websocket.manager import ws_manager

logger = logging.getLogger(__name__)
router = APIRouter(prefix="/webhook", tags=["webhook"])


@router.post("/tradingview", status_code=200)
@Depends(RateLimiter(times=60, seconds=60))
async def tradingview_webhook(
    payload: TradingViewWebhook,
):
    if payload.secret and payload.secret != settings.WEBHOOK_SECRET:
        raise HTTPException(status_code=403, detail="Invalid webhook secret")

    direction = TradeDirection.BUY if payload.direction.upper() == "BUY" else TradeDirection.SELL

    signal = TradeSignal(
        channel=payload.channel,
        direction=direction,
        entry=payload.entry,
        sl=payload.sl,
        tp1=payload.tp1,
        tp2=payload.tp2,
        tp3=payload.tp3,
        rr=payload.rr,
        source=SignalSource.PINE_SCRIPT,
        symbol=payload.symbol,
        timeframe=payload.timeframe,
        comment=payload.comment,
    )

    created = await trade_service.create_signal(signal)

    await ws_manager.broadcast({
        "type": "new_signal",
        "data": created.model_dump(mode="json"),
    }, channel=payload.channel)

    history = await trade_service.get_history(payload.channel)
    stats = await statistics_service.recalculate(payload.channel, history)

    await ws_manager.broadcast({
        "type": "statistics_updated",
        "data": stats.model_dump(mode="json"),
    }, channel=payload.channel)

    logger.info(f"Webhook signal received: {direction} {payload.symbol} @ {payload.entry}")
    return {"status": "ok", "signal_id": created.id}
