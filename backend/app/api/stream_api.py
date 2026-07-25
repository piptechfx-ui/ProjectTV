from fastapi import APIRouter
from app.models.stream import StreamHealth
from app.services.stream_service import stream_health_service

router = APIRouter(prefix="/stream", tags=["stream"])


@router.get("/health/{channel}", response_model=StreamHealth)
async def get_stream_health(channel: str):
    return await stream_health_service.get(channel)


@router.post("/health", response_model=StreamHealth)
async def update_stream_health(health: StreamHealth):
    result = await stream_health_service.update(health)
    from app.websocket.manager import ws_manager
    await ws_manager.broadcast({
        "type": "stream_health",
        "data": result.model_dump(),
    }, channel=health.channel)
    return result
