#!/usr/bin/env python3
"""Standalone local state simulator for AsterShell.

The panel only keeps simulated state in memory and serves a local control UI on
127.0.0.1. It also exposes a private mock Dconsole NDJSON Unix socket so game
session/library flows can be exercised without the real daemon, compositor,
input devices, or system services.
"""
from __future__ import annotations

import argparse
import copy
import json
import os
import signal
import socket
import stat
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, unquote, urlparse

BASE_DIR = Path(__file__).resolve().parent
INDEX_PATH = BASE_DIR / "index.html"
DEFAULT_SOCKET = "/tmp/aster-state-panel-dconsole.sock"
DEFAULT_PORT = 8791
MAX_BODY = 1024 * 1024
MAX_EVENTS = 400
MAX_NOTIFICATIONS = 30
MAX_RECENT_SESSIONS = 30

ART_COLORS = ("#4f86c6", "#e76f51", "#6d597a", "#40916c")
DEMO_TRACKS = (
    {"title": "Luz de Neón", "artist": "Horizonte · Demo", "album": "Neón", "length": 213.0},
    {"title": "Marea Tardía", "artist": "Horizonte · Demo", "album": "Mareas", "length": 184.0},
    {"title": "Cielo de Cristal", "artist": "Horizonte · Demo", "album": "Cristal", "length": 246.0},
)
BATTERY_STATE_TEXT = {
    "charging": "Cargando",
    "discharging": "En uso",
    "fully_charged": "Carga completa",
    "pending_charge": "Carga pendiente",
    "pending_discharge": "Descarga pendiente",
    "unknown": "Estado pendiente",
}


def clamp(value: float, low: float, high: float) -> float:
    return max(low, min(high, value))


def as_bool(value, default=False) -> bool:
    if isinstance(value, bool):
        return value
    if isinstance(value, (int, float)):
        return value != 0
    if isinstance(value, str):
        lowered = value.strip().lower()
        if lowered in ("1", "true", "yes", "on", "enabled"):
            return True
        if lowered in ("0", "false", "no", "off", "disabled"):
            return False
    return default


def as_float(value, default: float) -> float:
    try:
        result = float(value)
        return result if result == result else default
    except (TypeError, ValueError):
        return default


def as_int(value, default: int) -> int:
    try:
        return int(float(value))
    except (TypeError, ValueError):
        return default


def normalize_choice(value, choices, default):
    if value is None:
        return default
    text = str(value).strip().lower().replace("-", "_").replace(" ", "_")
    aliases = {
        "full": "fully_charged",
        "fullcharge": "fully_charged",
        "fullycharged": "fully_charged",
        "pendingcharge": "pending_charge",
        "pendingdischarge": "pending_discharge",
        "charge": "charging",
        "discharge": "discharging",
    }
    text = aliases.get(text, text)
    if text not in choices:
        raise ValueError(f"valor no válido: {value!r} (esperado: {', '.join(choices)})")
    return text


def make_games() -> list[dict]:
    games = []
    for index in range(12):
        number = index + 1
        games.append(
            {
                "id": number,
                "title": f"Game {number} - Artwork",
                "platform": ("GBA", "N64", "PC")[index % 3],
                "source": "custom",
                "external_id": f"sim-{number}",
                "launch_uri": f"aster-sim://game/{number}",
                "iconUrl": f"/api/art/{number}/cover.svg",
                "cover_url": f"/api/art/{number}/cover.svg",
                "bannerUrl": f"/api/art/{number}/banner.svg",
                "bgUrl": f"/api/art/{number}/banner.svg",
                "last_played_at": 1700000000 - index * 100,
                "play_time_seconds": 3600 * index,
                "playtime_sec": 3600 * index,
                "is_installed": index < 10,
                "is_favorite": index in (0, 2, 5),
                "is_hidden": False,
                "color": ART_COLORS[index % len(ART_COLORS)],
            }
        )
    return games


class PanelState:
    """In-memory simulated AsterShell state and event history."""

    def __init__(self, port: int = DEFAULT_PORT, socket_path: str = DEFAULT_SOCKET):
        self.lock = threading.RLock()
        self.http_port = port
        self.socket_path = socket_path
        self.hub: DconsoleHub | None = None
        self.events: list[dict] = []
        self.next_event = 1
        self.next_notification = 1
        self.next_session = 1000
        self._reset_locked()

    # ------------------------------------------------------------------ reset
    def _reset_locked(self) -> None:
        self.notifications: list[dict] = []
        self.battery = {
            "available": True,
            "level": 0.72,
            "state": "discharging",
            "health": 0.92,
            "profile": "balanced",
            "secondsRemaining": 5400,
        }
        self.media = {
            "available": True,
            "title": DEMO_TRACKS[0]["title"],
            "artist": DEMO_TRACKS[0]["artist"],
            "album": DEMO_TRACKS[0]["album"],
            "playing": True,
            "position": 52.0,
            "duration": DEMO_TRACKS[0]["length"],
            "sourceName": "Simulador local",
            "shuffle": False,
            "repeat": False,
            "canPrevious": True,
            "canNext": True,
            "canToggle": True,
        }
        self.media_index = 0
        self.audio = {
            "available": True,
            "volume": 0.6,
            "muted": False,
            "sinkName": "Salida simulada",
        }
        self.network = {
            "wifiState": "enabled",
            "connected": True,
            "ssid": "AsterLab",
            "signal": 78,
            "security": "WPA2",
            "networks": [
                {"ssid": "AsterLab", "signal": 78, "security": "WPA2", "active": True},
                {"ssid": "Vecino-5G", "signal": 54, "security": "WPA2", "active": False},
                {"ssid": "Cafetería", "signal": 31, "security": "--", "active": False},
            ],
        }
        self.games = make_games()
        self.overlay_active = False
        self.session: dict | None = None
        self.pending: dict | None = None
        self.game_status = "idle"
        self.game_error = ""
        self.recent: list[dict] = []
        for game in self.games:
            game["_original_last_played"] = game["last_played_at"]
            game["_original_playtime"] = game["playtime_sec"]

    def reset(self) -> dict:
        with self.lock:
            self._reset_locked()
            self._record_locked("panel", "panel.reset", {"simulated": True})
            return self.snapshot_locked()

    def set_hub(self, hub: "DconsoleHub") -> None:
        with self.lock:
            self.hub = hub
            self.socket_path = str(hub.path)

    # ------------------------------------------------------------------ utils
    def _record_locked(self, kind: str, topic: str, data, *, dconsole: bool = False) -> dict:
        event = {
            "seq": self.next_event,
            "ts": time.time(),
            "kind": kind,
            "topic": topic,
            "data": copy.deepcopy(data),
        }
        if dconsole:
            event["envelope"] = {"v": 1, "type": "event", "topic": topic, "data": copy.deepcopy(data)}
        self.next_event += 1
        self.events.append(event)
        if len(self.events) > MAX_EVENTS:
            del self.events[: -MAX_EVENTS]
        if dconsole and self.hub is not None:
            self.hub.broadcast_topic(topic, data)
        return event

    def _art_url(self, path: str) -> str:
        if path.startswith("/"):
            return f"http://127.0.0.1:{self.http_port}{path}"
        return path

    def _public_game(self, game: dict) -> dict:
        result = copy.deepcopy(game)
        for key in ("_original_last_played", "_original_playtime"):
            result.pop(key, None)
        for key in ("iconUrl", "cover_url", "bannerUrl", "bgUrl"):
            result[key] = self._art_url(result.get(key, ""))
        return result

    def _battery_view_locked(self) -> dict:
        battery = copy.deepcopy(self.battery)
        available = bool(battery["available"])
        level = clamp(as_float(battery["level"], 0.0), 0.0, 1.0)
        battery["level"] = round(level, 4)
        battery["label"] = (
            f"{int(level * 100 + 0.5)}% de carga" if available else "Sin batería detectada"
        )
        battery["stateText"] = (
            "Sin batería" if not available else BATTERY_STATE_TEXT.get(battery["state"], "Estado pendiente")
        )
        return battery

    def _media_view_locked(self) -> dict:
        media = copy.deepcopy(self.media)
        media["duration"] = max(0.0, as_float(media.get("duration"), 0.0))
        media["position"] = clamp(as_float(media.get("position"), 0.0), 0.0, media["duration"])
        return media

    def _network_view_locked(self) -> dict:
        network = copy.deepcopy(self.network)
        if network.get("wifiState") != "enabled":
            network["connected"] = False
        return network

    def _session_view_locked(self) -> dict | None:
        if not self.session:
            return None
        session = copy.deepcopy(self.session)
        started = as_int(session.get("started_at"), int(time.time()))
        live = max(0, int(time.time()) - started)
        session["duration_sec"] = max(as_int(session.get("duration_sec"), 0), live)
        return session

    def _session_status_locked(self) -> dict:
        session = self._session_view_locked()
        pending = copy.deepcopy(self.pending) if self.pending else None
        state = self.game_status
        if session:
            state = "active"
        elif pending:
            state = "starting"
        elif state == "active":
            state = "idle"
        status = {"state": state, "active": session is not None, "session": session}
        if pending:
            status["pending"] = pending
        if self.game_error:
            status["error"] = self.game_error
        return status

    def _game_snapshot_locked(self) -> dict:
        status = self._session_status_locked()
        clients = self.hub.client_count() if self.hub else 0
        return {
            "active": status["active"],
            "status": status["state"],
            "session": status["session"],
            "pending": status.get("pending"),
            "error": status.get("error", ""),
            "recent": copy.deepcopy(self.recent),
            "games": [self._public_game(game) for game in self.games],
            "dconsole": {
                "socket": self.socket_path,
                "clients": clients,
                "connected": clients > 0,
            },
        }

    def dconsole_info(self) -> dict:
        with self.lock:
            clients = self.hub.client_count() if self.hub else 0
            return {
                "socket": self.socket_path,
                "clients": clients,
                "connected": clients > 0,
                "protocol": 1,
                "transport": "ndjson-unix",
            }

    # --------------------------------------------------------------- snapshots
    def snapshot_locked(self) -> dict:
        battery = self._battery_view_locked()
        media = self._media_view_locked()
        audio = copy.deepcopy(self.audio)
        network = self._network_view_locked()
        entries = copy.deepcopy(self.notifications)
        game = self._game_snapshot_locked()
        compat = {
            "hasBattery": bool(battery["available"]),
            "batteryLevel": battery["level"] if battery["available"] else -1,
            "batteryText": battery["label"],
            "batteryState": battery["stateText"],
            "audioAvailable": bool(audio["available"]),
            "volume": audio["volume"],
            "muted": bool(audio["muted"]),
            "trackTitle": media["title"] if media["available"] else "",
            "trackArtist": media["artist"] if media["available"] else "",
            "trackAlbum": media["album"] if media["available"] else "",
            "wifiState": network["wifiState"],
            "notificationCount": len(entries),
            "gameActive": bool(game["active"]),
            "gameSession": game["session"],
        }
        return {
            "ok": True,
            "simulated": True,
            "panel": {
                "bind": "127.0.0.1",
                "port": self.http_port,
                "socket": self.socket_path,
                "safety": {
                    "host_notifications": False,
                    "system_services": False,
                    "input_devices": False,
                    "compositor_actions": False,
                    "lock_actions": False,
                },
            },
            "notifications": {
                "entries": entries,
                "count": len(entries),
                "simulated": True,
                "transport": "panel-only",
            },
            "battery": battery,
            "media": media,
            "audio": audio,
            "network": network,
            "game": game,
            "compat": compat,
            "latestEvent": self.next_event - 1,
        }

    def snapshot(self) -> dict:
        with self.lock:
            return self.snapshot_locked()

    def health(self) -> dict:
        with self.lock:
            return {
                "ok": True,
                "service": "aster-state-panel",
                "bind": "127.0.0.1",
                "port": self.http_port,
                "simulated": True,
                "dconsole": {
                    "socket": self.socket_path,
                    "clients": self.hub.client_count() if self.hub else 0,
                },
                "safety": {
                    "host_notifications": False,
                    "system_services": False,
                    "input_devices": False,
                    "compositor_actions": False,
                    "lock_actions": False,
                },
            }

    # ------------------------------------------------------------------ events
    def events_since(self, since: int, limit: int = 200) -> dict:
        with self.lock:
            latest = self.next_event - 1
            selected = [copy.deepcopy(event) for event in self.events if event["seq"] > since]
            if limit > 0:
                selected = selected[-limit:]
            return {"events": selected, "latest": latest, "count": len(selected)}

    def clear_events(self) -> dict:
        with self.lock:
            self.events.clear()
            return {"cleared": True, "latest": self.next_event - 1}

    # ----------------------------------------------------------- notifications
    def add_notification(self, payload: dict) -> dict:
        with self.lock:
            summary = str(payload.get("summary") or payload.get("title") or "Notificación de prueba")[:140]
            body = str(payload.get("body") or payload.get("message") or "")[:500]
            app_name = str(payload.get("appName") or payload.get("app") or "Aster State Panel")[:100]
            urgency_raw = payload.get("urgency", 1)
            if isinstance(urgency_raw, str):
                urgency = {"low": 0, "normal": 1, "critical": 2}.get(urgency_raw.strip().lower(), 1)
            else:
                urgency = max(0, min(2, as_int(urgency_raw, 1)))
            entry = {
                "id": f"n{self.next_notification}",
                "summary": summary,
                "body": body,
                "appName": app_name,
                "app_name": app_name,
                "urgency": urgency,
                "timestamp": int(time.time() * 1000),
                "simulated": True,
            }
            self.next_notification += 1
            self.notifications.append(entry)
            if len(self.notifications) > MAX_NOTIFICATIONS:
                del self.notifications[: -MAX_NOTIFICATIONS]
            self._record_locked("notification", "notification.posted", entry)
            return copy.deepcopy(entry)

    def dismiss_notification(self, notification_id: str) -> dict:
        with self.lock:
            before = len(self.notifications)
            self.notifications = [item for item in self.notifications if item.get("id") != notification_id]
            removed = len(self.notifications) != before
            if removed:
                self._record_locked("notification", "notification.dismissed", {"id": notification_id})
            return {"dismissed": removed, "id": notification_id}

    def clear_notifications(self) -> dict:
        with self.lock:
            count = len(self.notifications)
            self.notifications.clear()
            self._record_locked("notification", "notification.cleared", {"count": count})
            return {"cleared": count}

    # ----------------------------------------------------------------- battery
    def update_battery(self, payload: dict) -> dict:
        with self.lock:
            battery = self.battery
            if "available" in payload:
                battery["available"] = as_bool(payload["available"], battery["available"])
            if "level" in payload:
                level = as_float(payload["level"], battery["level"])
                if level > 1.0:
                    level /= 100.0
                battery["level"] = round(clamp(level, 0.0, 1.0), 4)
            if "state" in payload:
                battery["state"] = normalize_choice(payload["state"], tuple(BATTERY_STATE_TEXT), battery["state"])
            if "profile" in payload:
                battery["profile"] = normalize_choice(payload["profile"], ("power-saver", "balanced", "performance"), battery["profile"])
            if "health" in payload:
                health = as_float(payload["health"], battery["health"])
                if health > 1.0:
                    health /= 100.0
                battery["health"] = round(clamp(health, 0.0, 1.0), 4)
            if "secondsRemaining" in payload or "seconds" in payload:
                raw = payload.get("secondsRemaining", payload.get("seconds"))
                battery["secondsRemaining"] = max(0, as_int(raw, battery["secondsRemaining"]))
            view = self._battery_view_locked()
            self._record_locked("system", "system.battery", view)
            return view

    # ------------------------------------------------------------------- media
    def _apply_demo_track_locked(self, index: int) -> None:
        self.media_index = index % len(DEMO_TRACKS)
        track = DEMO_TRACKS[self.media_index]
        self.media.update(
            {
                "title": track["title"],
                "artist": track["artist"],
                "album": track["album"],
                "duration": track["length"],
                "position": 0.0,
            }
        )

    def update_media(self, payload: dict) -> dict:
        with self.lock:
            media = self.media
            if "available" in payload:
                media["available"] = as_bool(payload["available"], media["available"])
            for key in ("title", "artist", "album", "sourceName"):
                if key in payload:
                    media[key] = str(payload[key])[:180]
            for key in ("playing", "shuffle", "repeat"):
                if key in payload:
                    media[key] = as_bool(payload[key], media[key])
            if "duration" in payload:
                media["duration"] = max(0.0, as_float(payload["duration"], media["duration"]))
            if "position" in payload:
                media["position"] = max(0.0, as_float(payload["position"], media["position"]))
            media["position"] = clamp(media["position"], 0.0, media["duration"])
            view = self._media_view_locked()
            self._record_locked("system", "system.media", view)
            return view

    def media_action(self, payload: dict) -> dict:
        action = str(payload.get("action") or "").strip().lower()
        with self.lock:
            if action in ("toggle", "playpause", "play_pause"):
                if self.media["available"]:
                    self.media["playing"] = not self.media["playing"]
            elif action == "play":
                self.media["playing"] = True
            elif action == "pause":
                self.media["playing"] = False
            elif action == "stop":
                self.media["playing"] = False
                self.media["position"] = 0.0
            elif action == "next":
                self._apply_demo_track_locked(self.media_index + 1)
            elif action == "previous":
                self._apply_demo_track_locked(self.media_index - 1)
            elif action == "shuffle":
                self.media["shuffle"] = not self.media["shuffle"]
            elif action == "repeat":
                self.media["repeat"] = not self.media["repeat"]
            elif action == "seek":
                position = as_float(payload.get("position"), self.media["position"])
                self.media["position"] = clamp(position, 0.0, self.media["duration"])
            else:
                raise ValueError(f"acción de medios no válida: {action!r}")
            view = self._media_view_locked()
            self._record_locked("system", "system.media", view,)
            return {"action": action, "media": view}

    # ------------------------------------------------------------------- audio
    def update_audio(self, payload: dict) -> dict:
        with self.lock:
            audio = self.audio
            if "available" in payload:
                audio["available"] = as_bool(payload["available"], audio["available"])
            if "volume" in payload:
                volume = as_float(payload["volume"], audio["volume"])
                if volume > 1.0:
                    volume /= 100.0
                audio["volume"] = round(clamp(volume, 0.0, 1.0), 4)
            if "muted" in payload:
                audio["muted"] = as_bool(payload["muted"], audio["muted"])
            if "sinkName" in payload:
                audio["sinkName"] = str(payload["sinkName"])[:120]
            view = copy.deepcopy(audio)
            self._record_locked("system", "system.audio", view)
            return view

    # ----------------------------------------------------------------- network
    def _refresh_network_rows_locked(self) -> None:
        network = self.network
        ssid = str(network.get("ssid") or "")
        signal = max(0, min(100, as_int(network.get("signal"), 0)))
        security = str(network.get("security") or "--")
        rows = [row for row in network.get("networks", []) if isinstance(row, dict)]
        active = None
        for row in rows:
            row["active"] = False
            if row.get("ssid") == ssid and active is None:
                active = row
        if active is None:
            active = {"ssid": ssid, "signal": signal, "security": security, "active": True}
            rows.insert(0, active)
        active.update(
            {
                "ssid": ssid,
                "signal": signal,
                "security": security,
                "active": bool(network.get("connected")) and network.get("wifiState") == "enabled",
            }
        )
        for row in rows:
            row["signal"] = max(0, min(100, as_int(row.get("signal"), 0)))
            row["ssid"] = str(row.get("ssid") or "Red")
            row["security"] = str(row.get("security") or "--")
            row["active"] = bool(row.get("active"))
        rows.sort(key=lambda row: (not row["active"], -row["signal"]))
        network["networks"] = rows[:12]

    def update_network(self, payload: dict) -> dict:
        with self.lock:
            network = self.network
            if "wifiState" in payload:
                network["wifiState"] = normalize_choice(
                    payload["wifiState"], ("enabled", "disabled", "unknown"), network["wifiState"]
                )
            if "connected" in payload:
                network["connected"] = as_bool(payload["connected"], network["connected"])
            if "ssid" in payload:
                network["ssid"] = str(payload["ssid"])[:120]
            if "security" in payload:
                network["security"] = str(payload["security"])[:40] or "--"
            if "signal" in payload:
                network["signal"] = max(0, min(100, as_int(payload["signal"], network["signal"])))
            if "networks" in payload:
                raw_rows = payload["networks"]
                if not isinstance(raw_rows, list):
                    raise ValueError("networks debe ser una lista")
                rows = []
                for raw in raw_rows[:12]:
                    if not isinstance(raw, dict):
                        continue
                    rows.append(
                        {
                            "ssid": str(raw.get("ssid") or "Red")[:120],
                            "signal": max(0, min(100, as_int(raw.get("signal"), 0))),
                            "security": str(raw.get("security") or "--")[:40],
                            "active": as_bool(raw.get("active"), False),
                        }
                    )
                if rows:
                    network["networks"] = rows
            if network["wifiState"] == "disabled":
                network["connected"] = False
            elif network["wifiState"] == "unknown":
                network["connected"] = False
            self._refresh_network_rows_locked()
            view = self._network_view_locked()
            self._record_locked("system", "system.network", view)
            return view

    # ------------------------------------------------------------- game/session
    def _resolve_game_locked(self, payload: dict) -> dict:
        raw_id = payload.get("game_id", payload.get("id"))
        if raw_id is not None:
            game_id = as_int(raw_id, -1)
            for game in self.games:
                if game["id"] == game_id:
                    return game
            if payload.get("title"):
                return {
                    "id": game_id if game_id > 0 else len(self.games) + 1,
                    "title": str(payload["title"])[:180],
                    "platform": str(payload.get("platform") or "PC")[:40],
                    "source": str(payload.get("source") or "custom")[:40],
                    "external_id": str(payload.get("external_id") or f"sim-{game_id}")[:120],
                }
            raise ValueError(f"game_id desconocido: {raw_id!r}")
        if payload.get("title"):
            return {
                "id": len(self.games) + 1,
                "title": str(payload["title"])[:180],
                "platform": str(payload.get("platform") or "PC")[:40],
                "source": str(payload.get("source") or "custom")[:40],
                "external_id": str(payload.get("external_id") or "sim-custom")[:120],
            }
        return self.games[0]

    def _end_session_locked(self, exit_code: int = 0, duration_override=None) -> dict | None:
        if not self.session:
            if self.pending:
                self.pending = None
                self.game_status = "idle"
                self.game_error = ""
            return None
        session = self.session
        started = as_int(session.get("started_at"), int(time.time()))
        now = int(time.time())
        live = max(0, now - started)
        duration = max(as_int(session.get("duration_sec"), 0), live)
        if duration_override is not None:
            duration = max(0, as_int(duration_override, duration))
        ended = copy.deepcopy(session)
        ended["duration_sec"] = duration
        record = {
            "id": session.get("session_id"),
            "game_id": session.get("game_id"),
            "game_title": session.get("title", ""),
            "source": session.get("source", ""),
            "started_at": started,
            "ended_at": now,
            "duration_sec": duration,
            "exit_code": exit_code,
        }
        self.recent.insert(0, record)
        if len(self.recent) > MAX_RECENT_SESSIONS:
            del self.recent[MAX_RECENT_SESSIONS:]
        self.session = None
        self.pending = None
        self.game_status = "idle"
        self.game_error = ""
        self._record_locked("dconsole", "session.ended", ended, dconsole=True)
        return ended

    def start_session(self, payload: dict, *, emit_starting: bool = False) -> dict:
        with self.lock:
            game = self._resolve_game_locked(payload)
            info = {
                "game_id": as_int(game.get("id"), 0),
                "title": str(game.get("title") or "Juego simulado"),
                "source": str(game.get("source") or "custom"),
                "external_id": str(game.get("external_id") or ""),
            }
            if self.session:
                self._end_session_locked(exit_code=0)
            if emit_starting:
                self.pending = info
                self.session = None
                self.game_status = "starting"
                self.game_error = ""
                starting = {"state": "starting", "active": False, "session": None, "pending": copy.deepcopy(info)}
                self._record_locked("dconsole", "session.starting", starting, dconsole=True)
            self.next_session += 1
            started_at = as_int(payload.get("started_at"), int(time.time()))
            session = {
                "session_id": self.next_session,
                "game_id": info["game_id"],
                "title": info["title"],
                "source": info["source"],
                "external_id": info["external_id"],
                "pid": as_int(payload.get("pid"), 42000 + (self.next_session % 1000)),
                "started_at": started_at,
                "duration_sec": max(0, as_int(payload.get("duration_sec"), 0)),
            }
            self.pending = None
            self.game_error = ""
            self.game_status = "active"
            self.session = session
            event = self._record_locked(
                "dconsole", "session.started", copy.deepcopy(session), dconsole=True
            )
            return {
                "game": self._game_snapshot_locked(),
                "session": self._session_view_locked(),
                "event": copy.deepcopy(event),
            }

    def stop_session(self, payload: dict | None = None) -> dict:
        payload = payload or {}
        with self.lock:
            had_session = self.session is not None
            ended = self._end_session_locked(
                exit_code=as_int(payload.get("exit_code"), 0),
                duration_override=payload.get("duration_sec"),
            )
            return {
                "stopped": had_session and ended is not None,
                "ended": ended,
                "game": self._game_snapshot_locked(),
            }

    def fail_session(self, payload: dict) -> dict:
        with self.lock:
            message = str(payload.get("error") or payload.get("message") or "Fallo simulado de lanzamiento")
            pending = self.pending
            if not pending:
                try:
                    game = self._resolve_game_locked(payload)
                    pending = {
                        "game_id": as_int(game.get("id"), 0),
                        "title": str(game.get("title") or "Juego simulado"),
                        "source": str(game.get("source") or "custom"),
                        "external_id": str(game.get("external_id") or ""),
                    }
                except ValueError:
                    pending = None
            if self.session:
                self._end_session_locked(exit_code=1)
            self.pending = None
            self.session = None
            self.game_error = message
            self.game_status = "failed"
            status = {"state": "failed", "active": False, "session": None, "error": message}
            if pending:
                status["pending"] = copy.deepcopy(pending)
            event = self._record_locked("dconsole", "session.failed", status, dconsole=True)
            return {"game": self._game_snapshot_locked(), "event": copy.deepcopy(event)}

    def set_starting(self, payload: dict) -> dict:
        with self.lock:
            if self.session:
                raise ValueError("ya hay una sesión activa")
            game = self._resolve_game_locked(payload)
            info = {
                "game_id": as_int(game.get("id"), 0),
                "title": str(game.get("title") or "Juego simulado"),
                "source": str(game.get("source") or "custom"),
                "external_id": str(game.get("external_id") or ""),
            }
            self.pending = info
            self.game_status = "starting"
            self.game_error = ""
            status = {"state": "starting", "active": False, "session": None, "pending": copy.deepcopy(info)}
            event = self._record_locked("dconsole", "session.starting", status, dconsole=True)
            return {"game": self._game_snapshot_locked(), "event": copy.deepcopy(event)}

    def handle_game_action(self, payload: dict) -> dict:
        action = str(payload.get("action") or payload.get("state") or "").strip().lower()
        if not action:
            if payload.get("active") is True:
                action = "start"
            elif payload.get("active") is False:
                action = "stop"
            elif "game_id" in payload or "title" in payload:
                action = "start"
            else:
                raise ValueError("falta action (start, starting, stop, fail)")
        if action in ("start", "active", "begin"):
            return self.start_session(payload)
        if action in ("starting", "pending"):
            return self.set_starting(payload)
        if action in ("stop", "end", "idle"):
            return self.stop_session(payload)
        if action in ("fail", "failed", "error"):
            return self.fail_session(payload)
        raise ValueError(f"acción de sesión no válida: {action!r}")

    # ------------------------------------------------------------- Dconsole IPC
    def broadcast_event(self, payload: dict) -> dict:
        topic = str(payload.get("topic") or "").strip()
        if not topic:
            raise ValueError("falta topic")
        data = payload.get("data")
        with self.lock:
            event = self._record_locked("dconsole", topic, data, dconsole=True)
            return copy.deepcopy(event)

    def handle_dconsole_message(self, message) -> dict | None:
        if not isinstance(message, dict):
            return {"v": 1, "type": "response", "id": "", "ok": False, "error": "invalid message"}
        request_id = str(message.get("id") or "")
        if message.get("type") != "command":
            return {
                "v": 1,
                "type": "response",
                "id": request_id,
                "ok": False,
                "error": "expected command",
            }
        action = str(message.get("action") or "")
        try:
            data = self._dconsole_action(action, message)
        except ValueError as exc:
            return {
                "v": 1,
                "type": "response",
                "id": request_id,
                "ok": False,
                "error": str(exc),
            }
        return {"v": 1, "type": "response", "id": request_id, "ok": True, "data": data}

    def _dconsole_action(self, action: str, message: dict):
        if action == "session.active":
            with self.lock:
                return self._session_status_locked()
        if action == "session.recent":
            limit = max(0, as_int(message.get("limit"), 50))
            with self.lock:
                return {"sessions": copy.deepcopy(self.recent[:limit])}
        if action == "session.stop":
            with self.lock:
                had = self.session is not None
                ended = self._end_session_locked(exit_code=0)
                return {"stopped": had and ended is not None, "session": ended}
        if action == "library.list":
            return self._dconsole_library_list(message)
        if action == "library.detail":
            with self.lock:
                game_id = as_int(message.get("game_id"), -1)
                for game in self.games:
                    if game["id"] == game_id:
                        return {"game": self._public_game(game)}
            raise ValueError("game not found")
        if action == "library.launch":
            with self.lock:
                game = self._resolve_game_locked(message)
                result = self.start_session({"game_id": game["id"]}, emit_starting=True)
                return {
                    "accepted": True,
                    "simulated": True,
                    "session": result["session"],
                }
        if action == "library.sync":
            data = {"upserted": 0, "uninstalled": 0, "duration_ms": 0, "simulated": True}
            with self.lock:
                self._record_locked("dconsole", "library.synced", data, dconsole=True)
            return data
        if action == "overlay.active":
            active = as_bool(message.get("active", message.get("value")), False)
            with self.lock:
                self.overlay_active = active
            return {"accepted": True, "simulated": True}
        if action == "status":
            with self.lock:
                return {
                    "type": "status",
                    "active": self.overlay_active,
                    "connected": False,
                    "grabbed": False,
                    "simulated": True,
                }
        if action == "release":
            return {"type": "ack", "action": "release", "ok": True, "simulated": True}
        raise ValueError(f"unknown action: {action}")

    def _dconsole_library_list(self, message: dict) -> dict:
        query = str(message.get("query") or "").strip().lower()
        platform = str(message.get("platform") or "").strip().lower()
        installed_only = as_bool(message.get("installed_only"), False)
        favorites_only = as_bool(message.get("favorites_only"), False)
        offset = max(0, as_int(message.get("offset"), 0))
        limit = max(0, as_int(message.get("limit"), 100))
        with self.lock:
            games = []
            for game in self.games:
                if query and query not in str(game.get("title") or "").lower():
                    continue
                if platform and str(game.get("platform") or "").lower() != platform:
                    continue
                if installed_only and not game.get("is_installed", True):
                    continue
                if favorites_only and not game.get("is_favorite", False):
                    continue
                games.append(self._public_game(game))
            total = len(games)
            page = games[offset : offset + limit] if limit > 0 else games[offset:]
            platform_counts: dict[str, int] = {}
            for game in games:
                key = str(game.get("platform") or "unknown")
                platform_counts[key] = platform_counts.get(key, 0) + 1
            return {
                "games": page,
                "counts": {"total": total, "simulated": True},
                "platform_counts": platform_counts,
            }


class _DconsoleClient:
    def __init__(self, sock: socket.socket):
        self.sock = sock
        self.send_lock = threading.Lock()
        self.closed = False

    def send(self, payload: dict) -> bool:
        data = (json.dumps(payload, ensure_ascii=False) + "\n").encode("utf-8")
        with self.send_lock:
            if self.closed:
                return False
            try:
                self.sock.sendall(data)
                return True
            except OSError:
                self.closed = True
                return False

    def close(self) -> None:
        with self.send_lock:
            self.closed = True
            try:
                self.sock.shutdown(socket.SHUT_RDWR)
            except OSError:
                pass
            try:
                self.sock.close()
            except OSError:
                pass


class DconsoleHub:
    """Private Unix NDJSON mock server compatible with Dconsole protocol v1."""

    def __init__(self, state: PanelState, path: str | Path):
        self.state = state
        self.path = Path(path).expanduser()
        self.lock = threading.RLock()
        self.clients: list[_DconsoleClient] = []
        self.listener: socket.socket | None = None
        self.thread: threading.Thread | None = None
        self.stop_event = threading.Event()
        self.owned = False

    def start(self) -> None:
        path_str = str(self.path)
        self.path.parent.mkdir(parents=True, exist_ok=True)
        if self.path.exists() or self.path.is_symlink():
            info = os.lstat(self.path)
            if not stat.S_ISSOCK(info.st_mode):
                raise RuntimeError(f"la ruta del socket existe y no es un socket: {self.path}")
            probe = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
            probe.settimeout(0.25)
            try:
                probe.connect(path_str)
            except OSError:
                probe.close()
                self.path.unlink()
            else:
                probe.close()
                raise RuntimeError(f"el socket ya está en uso: {self.path}")
        listener = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        try:
            listener.bind(path_str)
            os.chmod(path_str, 0o600)
            listener.listen(16)
            listener.settimeout(0.5)
        except OSError:
            listener.close()
            raise
        self.listener = listener
        self.owned = True
        self.thread = threading.Thread(target=self._accept_loop, name="dconsole-mock", daemon=True)
        self.thread.start()

    def stop(self) -> None:
        self.stop_event.set()
        listener = self.listener
        self.listener = None
        if listener is not None:
            try:
                listener.close()
            except OSError:
                pass
        with self.lock:
            clients = list(self.clients)
            self.clients.clear()
        for client in clients:
            client.close()
        if self.owned:
            try:
                if self.path.exists() and stat.S_ISSOCK(os.lstat(self.path).st_mode):
                    self.path.unlink()
            except OSError:
                pass
            self.owned = False

    def client_count(self) -> int:
        with self.lock:
            return len(self.clients)

    def broadcast_topic(self, topic: str, data) -> None:
        envelope = {"v": 1, "type": "event", "topic": topic, "data": data}
        self._broadcast(envelope)

    def _broadcast(self, payload: dict) -> None:
        with self.lock:
            clients = list(self.clients)
        dead = []
        for client in clients:
            if not client.send(payload):
                dead.append(client)
        if dead:
            with self.lock:
                self.clients = [client for client in self.clients if client not in dead]
            for client in dead:
                client.close()

    def _accept_loop(self) -> None:
        listener = self.listener
        while not self.stop_event.is_set() and listener is not None:
            try:
                connection, _ = listener.accept()
            except socket.timeout:
                continue
            except OSError:
                break
            client = _DconsoleClient(connection)
            with self.lock:
                self.clients.append(client)
                count = len(self.clients)
            print(f"[dconsole] cliente conectado ({count})", flush=True)
            threading.Thread(
                target=self._serve_client, args=(client,), name="dconsole-client", daemon=True
            ).start()

    def _serve_client(self, client: _DconsoleClient) -> None:
        try:
            stream = client.sock.makefile("rb")
            for raw in stream:
                line = raw.decode("utf-8", "replace").strip()
                if not line:
                    continue
                try:
                    message = json.loads(line)
                except json.JSONDecodeError:
                    client.send(
                        {"v": 1, "type": "response", "id": "", "ok": False, "error": "invalid json"}
                    )
                    continue
                response = self.state.handle_dconsole_message(message)
                if response is not None:
                    client.send(response)
        except OSError:
            pass
        finally:
            with self.lock:
                self.clients = [item for item in self.clients if item is not client]
                count = len(self.clients)
            client.close()
            print(f"[dconsole] cliente desconectado ({count})", flush=True)


def render_art(game: dict, kind: str) -> bytes:
    number = as_int(game.get("id"), 0)
    title = str(game.get("title") or f"Game {number}")
    safe_title = (
        title.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace('"', "&quot;")
    )
    color = str(game.get("color") or ART_COLORS[max(0, number - 1) % len(ART_COLORS)])
    if kind == "banner":
        width, height = 1200, 400
        body = (
            f'<ellipse cx="920" cy="200" rx="160" ry="160" fill="none" stroke="white" '
            f'stroke-width="20"/><text x="64" y="222" fill="white" font-size="54" '
            f'font-family="sans-serif">{safe_title}</text>'
        )
    else:
        width, height = 400, 560
        body = (
            f'<rect x="60" y="60" width="280" height="440" fill="none" stroke="white" '
            f'stroke-width="12"/><text x="200" y="292" text-anchor="middle" fill="white" '
            f'font-size="38" font-family="sans-serif">GAME {number}</text>'
        )
    svg = (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" '
        f'viewBox="0 0 {width} {height}" preserveAspectRatio="xMidYMid meet">'
        f'<rect width="{width}" height="{height}" fill="{color}"/>{body}</svg>'
    )
    return svg.encode("utf-8")


class PanelRequestHandler(BaseHTTPRequestHandler):
    server_version = "AsterStatePanel/1.0"
    state: PanelState = None  # type: ignore[assignment]

    # Quiet default access log formatting; keep concise lines for /tmp logs.
    def log_request(self, code="-", size="-"):
        try:
            status = int(code)
        except (TypeError, ValueError):
            status = code
        try:
            print(f"[http] {self.command} {self.path} -> {status}", flush=True)
        except Exception:
            pass

    def log_message(self, fmt, *args):
        try:
            print(f"[http] {self.address_string()} {fmt % args}", flush=True)
        except Exception:
            pass

    # --------------------------------------------------------------- responses
    def send_json(self, payload: dict, status: int = 200) -> None:
        raw = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(raw)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.end_headers()
        self.wfile.write(raw)

    def send_bytes(self, raw: bytes, content_type: str, status: int = 200) -> None:
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(raw)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.end_headers()
        self.wfile.write(raw)

    def read_json(self) -> dict:
        raw_length = self.headers.get("Content-Length")
        length = as_int(raw_length, 0) if raw_length is not None else 0
        if length < 0 or length > MAX_BODY:
            raise ValueError("cuerpo de la petición demasiado grande")
        raw = self.rfile.read(length) if length else b""
        if not raw.strip():
            return {}
        try:
            value = json.loads(raw.decode("utf-8"))
        except (UnicodeDecodeError, json.JSONDecodeError) as exc:
            raise ValueError(f"JSON no válido: {exc}") from exc
        if not isinstance(value, dict):
            raise ValueError("el cuerpo JSON debe ser un objeto")
        return value

    def dispatch_error(self, exc: Exception) -> None:
        if isinstance(exc, ValueError):
            self.send_json({"ok": False, "error": str(exc)}, status=400)
        else:
            print(f"[error] {type(exc).__name__}: {exc}", flush=True)
            self.send_json({"ok": False, "error": "error interno del panel"}, status=500)

    # -------------------------------------------------------------------- GET
    def do_GET(self):
        parsed = urlparse(self.path)
        path = parsed.path.rstrip("/") or "/"
        query = parse_qs(parsed.query)
        if path in ("/", "/index.html"):
            try:
                raw = INDEX_PATH.read_bytes()
            except OSError:
                self.send_json({"ok": False, "error": "falta index.html"}, status=500)
                return
            self.send_bytes(raw, "text/html; charset=utf-8")
            return
        if path == "/favicon.ico":
            self.send_response(204)
            self.end_headers()
            return
        if path == "/api/health":
            self.send_json(self.state.health())
            return
        if path == "/api/state":
            self.send_json(self.state.snapshot())
            return
        if path == "/api/dconsole":
            self.send_json({"ok": True, **self.state.dconsole_info()})
            return
        if path == "/api/events":
            try:
                since = as_int((query.get("since") or ["0"])[0], 0)
                limit = as_int((query.get("limit") or ["200"])[0], 200)
            except ValueError as exc:
                self.dispatch_error(exc)
                return
            self.send_json({"ok": True, **self.state.events_since(since, limit)})
            return
        if path.startswith("/api/art/"):
            parts = [part for part in path.split("/") if part]
            # /api/art/<id>/<kind>.svg
            if len(parts) == 4 and parts[3].endswith(".svg"):
                game_id = as_int(unquote(parts[2]), -1)
                kind = parts[3][:-4]
                with self.state.lock:
                    game = next((item for item in self.state.games if item["id"] == game_id), None)
                if game and kind in ("cover", "banner"):
                    self.send_bytes(render_art(game, kind), "image/svg+xml; charset=utf-8")
                    return
            self.send_json({"ok": False, "error": "arte no encontrado"}, status=404)
            return
        self.send_json({"ok": False, "error": "ruta no encontrada"}, status=404)

    # ------------------------------------------------------------------- POST
    def do_POST(self):
        self._handle_mutation("POST")

    def do_PATCH(self):
        self._handle_mutation("PATCH")

    def do_DELETE(self):
        parsed = urlparse(self.path)
        path = parsed.path.rstrip("/") or "/"
        if path == "/api/notifications":
            self.send_json({"ok": True, **self.state.clear_notifications()})
            return
        self.send_json({"ok": False, "error": "ruta no encontrada"}, status=404)

    def _handle_mutation(self, method: str) -> None:
        parsed = urlparse(self.path)
        path = parsed.path.rstrip("/") or "/"
        try:
            payload = self.read_json()
            if path == "/api/notifications":
                entry = self.state.add_notification(payload)
                self.send_json({"ok": True, "notification": entry}, status=201)
                return
            if path == "/api/notifications/dismiss":
                notification_id = str(payload.get("id") or "")
                if not notification_id:
                    raise ValueError("falta id")
                result = self.state.dismiss_notification(notification_id)
                self.send_json({"ok": True, **result})
                return
            if path == "/api/notifications/clear":
                self.send_json({"ok": True, **self.state.clear_notifications()})
                return
            if path == "/api/battery":
                self.send_json({"ok": True, "battery": self.state.update_battery(payload)})
                return
            if path == "/api/media":
                self.send_json({"ok": True, "media": self.state.update_media(payload)})
                return
            if path == "/api/media/action":
                self.send_json({"ok": True, **self.state.media_action(payload)})
                return
            if path == "/api/audio":
                self.send_json({"ok": True, "audio": self.state.update_audio(payload)})
                return
            if path == "/api/network":
                self.send_json({"ok": True, "network": self.state.update_network(payload)})
                return
            if path in ("/api/game/session", "/api/game/action", "/api/game"):
                self.send_json({"ok": True, **self.state.handle_game_action(payload)})
                return
            if path == "/api/reset":
                self.send_json({"ok": True, "state": self.state.reset()})
                return
            if path == "/api/events/clear":
                self.send_json({"ok": True, **self.state.clear_events()})
                return
            if path == "/api/dconsole/event":
                event = self.state.broadcast_event(payload)
                self.send_json({"ok": True, "event": event}, status=201)
                return
            self.send_json({"ok": False, "error": "ruta no encontrada"}, status=404)
        except Exception as exc:
            self.dispatch_error(exc)

    # ------------------------------------------------------------- other verbs
    def do_OPTIONS(self):
        # Same-origin only: no CORS headers are exposed.
        self.send_response(204)
        self.send_header("Allow", "GET, POST, PATCH, DELETE")
        self.end_headers()


def build_http_server(port: int, state: PanelState) -> ThreadingHTTPServer:
    handler = type("BoundPanelRequestHandler", (PanelRequestHandler,), {"state": state})
    server = ThreadingHTTPServer(("127.0.0.1", port), handler)
    server.daemon_threads = True
    return server


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Panel local de estados simulados de AsterShell (solo 127.0.0.1)."
    )
    parser.add_argument(
        "--port",
        type=int,
        default=as_int(os.environ.get("ASTER_STATE_PANEL_PORT"), DEFAULT_PORT),
        help=f"puerto HTTP local (por defecto {DEFAULT_PORT})",
    )
    parser.add_argument(
        "--socket",
        default=os.environ.get("ASTER_STATE_PANEL_SOCKET", DEFAULT_SOCKET),
        help=f"socket Unix Dconsole simulado (por defecto {DEFAULT_SOCKET})",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv)
    if not (0 <= args.port <= 65535):
        print("puerto no válido", file=sys.stderr)
        return 2
    state = PanelState(port=args.port, socket_path=args.socket)
    try:
        httpd = build_http_server(args.port, state)
    except OSError as exc:
        print(f"no se pudo abrir 127.0.0.1:{args.port}: {exc}", file=sys.stderr)
        return 1
    state.http_port = httpd.server_address[1]
    hub = DconsoleHub(state, args.socket)
    try:
        hub.start()
    except Exception as exc:
        httpd.server_close()
        print(f"no se pudo abrir el socket Dconsole simulado {args.socket}: {exc}", file=sys.stderr)
        return 1
    state.set_hub(hub)
    print(f"AsterShell state panel: http://127.0.0.1:{state.http_port}/", flush=True)
    print(f"Dconsole mock socket: {hub.path}", flush=True)
    print(f"Use ASTER_DCONSOLE_SOCKET={hub.path} to point AsterShell at the mock.", flush=True)
    print("Solo simulación local: sin notificaciones del host, servicios reales, entrada ni compositor.", flush=True)

    def request_shutdown(signum, _frame):
        print(f"[panel] señal {signum}, cerrando…", flush=True)
        threading.Thread(target=httpd.shutdown, name="panel-shutdown", daemon=True).start()

    signal.signal(signal.SIGINT, request_shutdown)
    signal.signal(signal.SIGTERM, request_shutdown)
    try:
        httpd.serve_forever(poll_interval=0.2)
    finally:
        try:
            httpd.server_close()
        finally:
            hub.stop()
        print("[panel] detenido", flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
