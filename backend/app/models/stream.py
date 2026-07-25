from pydantic import BaseModel
from typing import Optional


class StreamStatus(str):
    OFFLINE = "OFFLINE"
    CONNECTING = "CONNECTING"
    STREAMING = "STREAMING"
    ERROR = "ERROR"
    RESTARTING = "RESTARTING"


class StreamHealth(BaseModel):
    channel: str
    status: str = StreamStatus.OFFLINE
    uptime_seconds: int = 0
    cpu_percent: float = 0.0
    memory_mb: float = 0.0
    ffmpeg_fps: float = 0.0
    bitrate_kbps: float = 0.0
    dropped_frames: int = 0
    last_heartbeat: Optional[float] = None
    error_message: Optional[str] = None
