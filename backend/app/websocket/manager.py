import json
import logging
from fastapi import WebSocket, WebSocketDisconnect
from typing import Optional

logger = logging.getLogger(__name__)


class WebSocketManager:
    def __init__(self):
        self.active_connections: dict[str, list[WebSocket]] = {}

    def connection_count(self) -> int:
        return sum(len(v) for v in self.active_connections.values())

    async def connect(self, websocket: WebSocket, channel: str = "all"):
        await websocket.accept()
        if channel not in self.active_connections:
            self.active_connections[channel] = []
        self.active_connections[channel].append(websocket)
        logger.info(f"WebSocket connected to channel '{channel}'. Total: {self.connection_count()}")

    async def disconnect(self, websocket: WebSocket, channel: str = "all"):
        if channel in self.active_connections:
            if websocket in self.active_connections[channel]:
                self.active_connections[channel].remove(websocket)
            if not self.active_connections[channel]:
                del self.active_connections[channel]
        logger.info(f"WebSocket disconnected from '{channel}'. Total: {self.connection_count()}")

    async def broadcast(self, message: dict, channel: Optional[str] = None):
        targets = set()
        if channel:
            if channel in self.active_connections:
                targets.update(self.active_connections[channel])
            if "all" in self.active_connections:
                targets.update(self.active_connections["all"])
        else:
            for connections in self.active_connections.values():
                targets.update(connections)

        dead = []
        for ws in targets:
            try:
                await ws.send_text(json.dumps(message))
            except Exception:
                dead.append(ws)

        for ws in dead:
            for ch, conns in self.active_connections.items():
                if ws in conns:
                    conns.remove(ws)

    async def send_personal(self, websocket: WebSocket, message: dict):
        try:
            await websocket.send_text(json.dumps(message))
        except Exception as e:
            logger.warning(f"Failed to send WS message: {e}")


ws_manager = WebSocketManager()
