from fastapi import APIRouter, WebSocket, WebSocketDisconnect, Query, Depends
from app.websocket.manager import ws_manager
from app.services.trade_service import trade_service
from app.services.statistics_service import statistics_service
from app.services.stream_service import stream_health_service

router = APIRouter()


@router.websocket("")
async def websocket_endpoint(
    websocket: WebSocket,
    channel: str = Query(default="all"),
):
    await ws_manager.connect(websocket, channel)

    try:
        active_signals = await trade_service.get_active_signals(channel)
        history = await trade_service.get_history(channel, limit=20)
        stats = await statistics_service.get(channel)
        health = await stream_health_service.get(channel)

        await ws_manager.send_personal(websocket, {
            "type": "initial_state",
            "data": {
                "channel": channel,
                "active_signals": [s.model_dump() for s in active_signals],
                "history": [h.model_dump() for h in history],
                "statistics": stats.model_dump(),
                "stream_health": health.model_dump(),
            }
        })

        while True:
            data = await websocket.receive_text()
            try:
                message = {"type": "pong", "timestamp": data}
                await ws_manager.send_personal(websocket, message)
            except Exception:
                pass

    except WebSocketDisconnect:
        await ws_manager.disconnect(websocket, channel)
