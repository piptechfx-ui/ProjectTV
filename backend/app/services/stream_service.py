from datetime import datetime
from typing import Optional
from app.models.stream import StreamHealth
from app.database.redis_client import redis_client


class StreamHealthService:
    def __init__(self):
        self.health_key = "stream:health"

    async def update(self, health: StreamHealth) -> StreamHealth:
        health.last_heartbeat = datetime.utcnow().timestamp()
        await redis_client.set(f"{self.health_key}:{health.channel}", health.model_dump(), ttl=120)
        return health

    async def get(self, channel: str) -> Optional[StreamHealth]:
        data = await redis_client.get(f"{self.health_key}:{channel}")
        if data:
            health = StreamHealth(**data)
            if health.last_heartbeat:
                age = datetime.utcnow().timestamp() - health.last_heartbeat
                if age > 60 and health.status == "STREAMING":
                    health.status = "ERROR"
                    health.error_message = "Heartbeat timeout"
            return health
        return StreamHealth(channel=channel, status="OFFLINE")

    async def is_healthy(self, channel: str) -> bool:
        health = await self.get(channel)
        return health.status == "STREAMING"


stream_health_service = StreamHealthService()
