#!/usr/bin/env python3
"""Check the private Dconsole session used by the visual integration test."""
import argparse
import json
import socket
import time

parser = argparse.ArgumentParser()
parser.add_argument("socket")
parser.add_argument("--stop", action="store_true")
parser.add_argument("--window", action="store_true")
args = parser.parse_args()

with socket.socket(socket.AF_UNIX) as client:
    client.settimeout(5)
    client.connect(args.socket)
    with client.makefile("rwb", buffering=0) as stream:
        sequence = 0

        def request(action):
            global sequence
            sequence += 1
            ident = str(sequence)
            stream.write((json.dumps(dict(v=1, type="command", id=ident, action=action)) + "\n").encode())
            while True:
                line = stream.readline()
                if not line:
                    raise RuntimeError("Dconsole se desconectó")
                response = json.loads(line)
                if response.get("id") == ident:
                    if not response.get("ok"):
                        raise RuntimeError(response.get("error", action))
                    return response.get("data")

        deadline = time.monotonic() + 12
        while time.monotonic() < deadline:
            data = request("session.active") or {}
            if data.get("active") and (data.get("session") or {}).get("title") == "Aster · Juego de prueba":
                break
            time.sleep(0.1)
        else:
            raise RuntimeError("No se registró la sesión de prueba")
        if args.window:
            deadline = time.monotonic() + 8
            while time.monotonic() < deadline:
                snapshot = request("compositor.state") or {}
                if any(w.get("is_active_game") and w.get("title") == "Aster · Juego de prueba"
                       for w in snapshot.get("windows", [])):
                    break
                time.sleep(0.1)
            else:
                raise RuntimeError("Dconsole no identificó la ventana del juego")
            data = snapshot
        if args.stop:
            request("session.stop")
            deadline = time.monotonic() + 8
            while time.monotonic() < deadline:
                data = request("session.active") or {}
                if not data.get("active"):
                    break
                time.sleep(0.1)
            else:
                raise RuntimeError("La sesión de prueba sigue activa")
        print(json.dumps(data))
