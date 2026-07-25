import httpx
import logging
from typing import Optional
from app.config import settings
from app.models.trade import TradeSignal, TradeStatus

logger = logging.getLogger(__name__)


class NotificationService:
    async def send_signal_notification(self, signal: TradeSignal):
        message = self._format_signal_message(signal)
        await self._send_telegram(message)
        await self._send_discord(message)
        await self._send_whatsapp(message)

    async def send_update_notification(self, signal: TradeSignal, status: TradeStatus):
        message = self._format_update_message(signal, status)
        await self._send_telegram(message)
        await self._send_discord(message)
        await self._send_whatsapp(message)

    def _format_signal_message(self, signal: TradeSignal) -> str:
        emoji = "🟢 BUY" if signal.direction.value == "BUY" else "🔴 SELL"
        lines = [
            f"🚨 NEW SIGNAL [{signal.channel.upper()}]",
            f"",
            f"{emoji}",
            f"Symbol: {signal.symbol}",
            f"Entry: {signal.entry}",
        ]
        if signal.tp1:
            lines.append(f"TP1: {signal.tp1} ✅")
        if signal.tp2:
            lines.append(f"TP2: {signal.tp2} ✅")
        if signal.tp3:
            lines.append(f"TP3: {signal.tp3} ✅")
        if signal.sl:
            lines.append(f"SL: {signal.sl} ❌")
        if signal.rr:
            lines.append(f"RR: 1:{signal.rr}")
        if signal.comment:
            lines.append(f"Note: {signal.comment}")
        lines.append(f"Time: {signal.timestamp.strftime('%H:%M:%S UTC')}")
        return "\n".join(lines)

    def _format_update_message(self, signal: TradeSignal, status: TradeStatus) -> str:
        status_emoji = {
            TradeStatus.TP1_HIT: "🎯",
            TradeStatus.TP2_HIT: "🎯🎯",
            TradeStatus.TP3_HIT: "🎯🎯🎯",
            TradeStatus.TP_HIT: "🏆",
            TradeStatus.SL_HIT: "💔",
            TradeStatus.CLOSED: "📌",
        }.get(status, "🔔")

        return (
            f"{status_emoji} [{signal.channel.upper()}] {signal.symbol}\n"
            f"Status: {status.value}\n"
            f"Entry: {signal.entry}"
        )

    async def _send_telegram(self, message: str):
        if not settings.TELEGRAM_BOT_TOKEN or not settings.TELEGRAM_CHAT_ID:
            return
        url = f"https://api.telegram.org/bot{settings.TELEGRAM_BOT_TOKEN}/sendMessage"
        try:
            async with httpx.AsyncClient(timeout=10.0) as client:
                await client.post(url, json={
                    "chat_id": settings.TELEGRAM_CHAT_ID,
                    "text": message,
                    "parse_mode": "Markdown",
                })
        except Exception as e:
            logger.error(f"Telegram notification failed: {e}")

    async def _send_discord(self, message: str):
        if not settings.DISCORD_WEBHOOK_URL:
            return
        try:
            async with httpx.AsyncClient(timeout=10.0) as client:
                await client.post(settings.DISCORD_WEBHOOK_URL, json={
                    "content": message,
                })
        except Exception as e:
            logger.error(f"Discord notification failed: {e}")

    async def _send_whatsapp(self, message: str):
        if not settings.WHATSAPP_API_KEY:
            return
        logger.info("WhatsApp notification placeholder - integrate with provider (Twilio/Gupshup/etc)")


notification_service = NotificationService()
