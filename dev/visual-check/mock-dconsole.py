"""Serve deterministic library data on a private test socket."""
import json
import socket
import sys
import threading
from pathlib import Path

from PIL import Image, ImageDraw

base = Path(sys.argv[1])
art = base / "art"
art.mkdir(exist_ok=True)
colors = ("#4f86c6", "#e76f51", "#6d597a", "#40916c")
games = []
for index in range(12):
    color = colors[index % len(colors)]
    cover = Image.new("RGB", (400, 560), color)
    draw = ImageDraw.Draw(cover)
    draw.rectangle((60, 60, 340, 500), outline="white", width=12)
    draw.text((90, 240), f"GAME {index + 1}", fill="white")
    cover_path = art / f"art-{index}.png"
    cover.save(cover_path)
    banner = Image.new("RGB", (1200, 400), color)
    ImageDraw.Draw(banner).ellipse((720, 40, 1040, 360), outline="white", width=20)
    banner_path = art / f"banner-{index}.png"
    banner.save(banner_path)
    games.append(dict(
        id=index + 1, title=f"Game {index + 1} - Artwork",
        platform=("GBA", "N64", "PC")[index % 3],
        iconUrl=str(cover_path), cover_url=str(cover_path),
        bannerUrl=str(banner_path), bgUrl=str(banner_path),
        last_played_at=1700000000 - index * 100, play_time_seconds=3600 * index,
    ))


def serve(client):
    try:
        with client, client.makefile("rwb", buffering=0) as stream:
            for line in stream:
                request = json.loads(line)
                data = {
                    "library.list": {"games": games},
                    "session.active": {"active": False},
                }.get(request["action"], {})
                response = {"v": 1, "type": "response", "id": request["id"],
                            "ok": True, "data": data}
                stream.write((json.dumps(response) + "\n").encode())
    except (OSError, ValueError, KeyError):
        pass


with socket.socket(socket.AF_UNIX) as server:
    server.bind(str(base / "dc.sock"))
    server.listen()
    while True:
        client, _ = server.accept()
        threading.Thread(target=serve, args=(client,), daemon=True).start()
