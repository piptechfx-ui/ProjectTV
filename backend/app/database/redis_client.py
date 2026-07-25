import json
import redis.asyncio as redis
from typing import Optional, Any
from app.config import settings


class RedisClient:
    def __init__(self):
        self.redis = None

    async def connect(self):
        self.redis = await redis.from_url(
            settings.REDIS_URL,
            encoding="utf-8",
            decode_responses=True,
        )

    async def close(self):
        if self.redis:
            await self.redis.close()

    async def set(self, key: str, value: Any, ttl: Optional[int] = None):
        await self.redis.set(key, json.dumps(value), ex=ttl)

    async def get(self, key: str) -> Optional[Any]:
        data = await self.redis.get(key)
        return json.loads(data) if data else None

    async def delete(self, key: str):
        await self.redis.delete(key)

    async def lpush(self, key: str, value: Any):
        await self.redis.lpush(key, json.dumps(value))

    async def lrange(self, key: str, start: int = 0, end: int = -1) -> list[Any]:
        data = await self.redis.lrange(key, start, end)
        return [json.loads(item) for item in data]

    async def publish(self, channel: str, message: Any):
        await self.redis.publish(channel, json.dumps(message))


redis_client = RedisClient()
