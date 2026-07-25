from typing import Optional
from supabase import create_client, Client
from app.config import settings


supabase_client: Optional[Client] = None


def init_supabase():
    global supabase_client
    if settings.SUPABASE_URL and settings.SUPABASE_KEY:
        supabase_client = create_client(settings.SUPABASE_URL, settings.SUPABASE_KEY)
    return supabase_client


def get_supabase() -> Optional[Client]:
    return supabase_client
