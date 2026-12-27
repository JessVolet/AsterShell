#!/usr/bin/env python3
"""Register and launch the local test scene through the private Dconsole socket."""
import json
import os
from pathlib import Path
import socket

title = "Aster · Juego de prueba"
launcher = str(Path(__file__).resolve().with_name("demo-game.sh"))
with socket.socket(socket.AF_UNIX) as client:
    client.settimeout(10)
    client.connect(os.environ["ASTER_DCONSOLE_SOCKET"])
    with client.makefile("rwb", buffering=0) as stream:
        sequence = 0
        def command(action, **fields):
            global sequence
            sequence += 1
            request_id = str(sequence)
            stream.write((json.dumps(dict(v=1, type="command", id=request_id,
                                         action=action, **fields)) + "\n").encode())
            while True:
                line = stream.readline()
                if not line:
                    raise RuntimeError("Dconsole disconnected")
                response = json.loads(line)
                if response.get("id") == request_id:
                    if not response.get("ok"):
                        raise RuntimeError(response.get("error", action))
                    return response.get("data")
        games = (command("library.list", query=title, limit=100) or {}).get("games") or []
        game = next((g for g in games if g.get("launch_uri") == launcher), None)
        if not game:
            command("library.add_custom", title=title, launch_uri=launcher)
            games = (command("library.list", query=title, limit=100) or {}).get("games") or []
            game = next((g for g in games if g.get("launch_uri") == launcher), None)
        if not game:
            raise RuntimeError("No se encontró el juego de prueba")
        command("library.launch", game_id=game["id"])
