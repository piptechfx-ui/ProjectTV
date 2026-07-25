from fastapi import APIRouter
from app.api.signals import router as signals_router
from app.api.statistics_api import router as statistics_router
from app.api.stream_api import router as stream_router
from app.alerts.webhook_routes import router as webhook_router
from app.websocket.routes import router as ws_router

api_router = APIRouter()

api_router.include_router(signals_router)
api_router.include_router(statistics_router)
api_router.include_router(stream_router)
api_router.include_router(webhook_router)
api_router.include_router(ws_router, prefix="/ws")
