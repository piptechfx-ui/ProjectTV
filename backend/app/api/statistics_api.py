from fastapi import APIRouter
from app.models.statistics import Statistics, ChannelStats
from app.services.statistics_service import statistics_service
from app.services.trade_service import trade_service

router = APIRouter(prefix="/statistics", tags=["statistics"])


@router.get("/{channel}", response_model=Statistics)
async def get_channel_statistics(channel: str):
    history = await trade_service.get_history(channel)
    return await statistics_service.recalculate(channel, history)


@router.get("", response_model=ChannelStats)
async def get_all_statistics():
    channels = ["gold", "nasdaq", "forex", "btc"]
    stats = ChannelStats()
    for ch in channels:
        history = await trade_service.get_history(ch)
        s = await statistics_service.recalculate(ch, history)
        setattr(stats, ch, s)
    return stats
