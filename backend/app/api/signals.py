from fastapi import APIRouter, HTTPException
from typing import Optional
from app.models.trade import TradeSignal, TradeUpdate, TradeStatus, TradeHistoryItem
from app.services.trade_service import trade_service
from app.services.statistics_service import statistics_service
from app.websocket.manager import ws_manager

router = APIRouter(prefix="/signals", tags=["signals"])


@router.get("/{channel}/active", response_model=list[TradeSignal])
async def get_active_signals(channel: str):
    return await trade_service.get_active_signals(channel)


@router.get("/{channel}/history", response_model=list[TradeHistoryItem])
async def get_history(channel: str, limit: int = 100):
    return await trade_service.get_history(channel, limit)


@router.get("/{signal_id}", response_model=TradeSignal)
async def get_signal(signal_id: str):
    signal = await trade_service.get_signal(signal_id)
    if not signal:
        raise HTTPException(status_code=404, detail="Signal not found")
    return signal


@router.post("", response_model=TradeSignal)
async def create_signal(signal: TradeSignal):
    created = await trade_service.create_signal(signal)
    await ws_manager.broadcast({
        "type": "new_signal",
        "data": created.model_dump(),
    }, channel=created.channel)
    return created


@router.patch("/{signal_id}/status", response_model=TradeSignal)
async def update_signal_status(signal_id: str, update: TradeUpdate):
    updated = await trade_service.update_signal_status(signal_id, update.status, update.price)
    if not updated:
        raise HTTPException(status_code=404, detail="Signal not found")

    await ws_manager.broadcast({
        "type": "signal_updated",
        "data": updated.model_dump(),
    }, channel=updated.channel)

    history = await trade_service.get_history(updated.channel)
    stats = await statistics_service.recalculate(updated.channel, history)

    await ws_manager.broadcast({
        "type": "statistics_updated",
        "data": stats.model_dump(),
    }, channel=updated.channel)

    return updated
