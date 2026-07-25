"""
Smoke tests for the TradingTV backend scaffold.

These are deliberately minimal and run fully in-memory (no DB/Redis required)
so they pass on the very first CI run.
"""

from __future__ import annotations

import sys
from pathlib import Path

BACKEND_DIR = Path(__file__).resolve().parents[1]
PROJECT_DIR = BACKEND_DIR.parent
sys.path.insert(0, str(BACKEND_DIR))
sys.path.insert(0, str(PROJECT_DIR))


def test_backend_packages_import_smoke():
    from app import config as _config  # noqa: F401
    from app.models import trade as _trade  # noqa: F401
    from app.models import statistics as _stats  # noqa: F401
    from app.models import webhook as _wh  # noqa: F401
    from app.models import stream as _stream  # noqa: F401
    from app.services import trade_service as _ts  # noqa: F401
    from app.services import statistics_service as _ss  # noqa: F401
    from app.services import notification_service as _ns  # noqa: F401
    from app.services import stream_service as _st  # noqa: F401
    from app.websocket import manager as _ws  # noqa: F401
    from plugins import discover as _discover  # noqa: F401
    assert True


def test_trade_model_validation():
    from app.models.trade import TradeSignal, TradeDirection, TradeStatus, SignalSource
    from datetime import datetime

    signal = TradeSignal(
        channel="gold",
        direction=TradeDirection.BUY,
        entry=3372.5,
        sl=3362.5,
        tp1=3382.5,
        tp2=3392.5,
        tp3=3402.5,
        source=SignalSource.PINE_SCRIPT,
        symbol="XAUUSD",
        timeframe="15m",
    )
    assert signal.direction == TradeDirection.BUY
    assert signal.status == TradeStatus.PENDING
    assert signal.entry == 3372.5
    assert isinstance(signal.timestamp, datetime)


def test_statistics_model_defaults():
    from app.models.statistics import Statistics

    s = Statistics(channel="gold")
    assert s.channel == "gold"
    assert s.total_trades == 0
    assert s.win_rate == 0.0
    assert s.profit_factor == 0.0


def test_config_settings_loads_without_env():
    from app.config import settings
    assert settings.APP_NAME == "TradingTV Backend"


def test_plugin_loader_discover():
    from plugins import discover
    indicators = discover("indicators")
    assert isinstance(indicators, list)
    overlays = discover("overlays")
    assert isinstance(overlays, list)
    outputs = discover("outputs")
    assert isinstance(outputs, list)
