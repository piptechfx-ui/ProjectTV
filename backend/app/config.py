from pydantic_settings import BaseSettings
from typing import Optional


class Settings(BaseSettings):
    APP_NAME: str = "TradingTV Backend"
    APP_VERSION: str = "1.0.0"
    DEBUG: bool = False

    DATABASE_URL: str = "postgresql://user:password@localhost:5432/tradingtv"
    SUPABASE_URL: Optional[str] = None
    SUPABASE_KEY: Optional[str] = None

    REDIS_URL: str = "redis://localhost:6379/0"

    WEBHOOK_SECRET: str = "your-webhook-secret"
    WS_SECRET: str = "your-ws-secret"

    TELEGRAM_BOT_TOKEN: Optional[str] = None
    TELEGRAM_CHAT_ID: Optional[str] = None
    DISCORD_WEBHOOK_URL: Optional[str] = None
    WHATSAPP_API_KEY: Optional[str] = None

    CORS_ORIGINS: list[str] = [
        "http://localhost:3000",
        "http://localhost:8000",
        "http://127.0.0.1:3000",
    ]

    HEALTH_CHECK_INTERVAL: int = 30
    HEALTH_CHECK_TIMEOUT: int = 10
    MAX_RESTARTS: int = 10

    class Config:
        env_file = ".env"
        case_sensitive = True


settings = Settings()
