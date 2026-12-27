#!/usr/bin/env python3
"""Local IPC integration test using a temporary Unix socket and Quickshell."""
import json
import os
from pathlib import Path
import socket
import shutil
import subprocess
import tempfile
import threading
import time

ROOT = Path(__file__).resolve().parents[1]


def main():
    with tempfile.TemporaryDirectory(prefix="aster-ipc-") as directory:
        tmp = Path(directory)
        runtime = tmp / "runtime"
        runtime.mkdir(mode=0o700)
        address = str(tmp / "mock.sock")
        server = socket.socket(socket.AF_UNIX)
        server.bind(address)
        server.listen(1)
        actions = []

        def serve():
            conn, _ = server.accept()
            with conn, conn.makefile("rwb", buffering=0) as stream:
                held = None
                for line in stream:
                    request = json.loads(line)
                    action = request["action"]
                    actions.append(action)
                    data = {
                        "session.active": {"active": True, "session": {"game_id": 7, "title": "Test", "started_at": 1}},
                        "library.detail": {"game": {"id": 7, "title": "Test", "ra_game_id": 42}},
                        "library.list": {"games": [{"id": 7, "title": "Test"}]},
                    }.get(action)
                    response = {"v": 1, "type": "response", "id": request["id"], "ok": True, "data": data}
                    if action == "overlay.active" and held is None and request.get("active"):
                        held = response
                        continue
                    if action == "overlay.active" and isinstance(held, dict):
                        stream.write((json.dumps(response) + "\n").encode())
                        stream.write((json.dumps(held) + "\n").encode())
                        held = False
                        continue
                    stream.write((json.dumps(response) + "\n").encode())

        threading.Thread(target=serve, daemon=True).start()
        (tmp / "quickshell").symlink_to(ROOT / "quickshell", target_is_directory=True)
        (tmp / "shell.qml").write_text('''import Quickshell
import QtQuick
import "quickshell/Services/Dconsole" as Sys
ShellRoot {
    Sys.DconsoleClient {
        id: client
        property bool tested: false
        property int replies: 0
        onConnectedChanged: if (connected) refreshLibrary("", 0)
        onActiveGameChanged: check()
        onGamesChanged: check()
        function check() {
            if (!tested && activeGame && activeGame.ra_game_id === 42 && games.length === 1) {
                tested=true
                setOverlayActive(true)
                setOverlayActive(false)
            }
        }
        onCompleted: function(action, data, error) {
            if (action !== "overlay.active") return
            replies++
            if (replies === 2) {
                if (overlayAcknowledged) console.warn("ASTER_IPC_TEST_FAIL stale acknowledgement")
                else setOverlayActive(true)
            } else if (replies === 3 && overlayAcknowledged) console.warn("ASTER_IPC_TEST_OK")
        }
    }
}
''')
        env = dict(os.environ, XDG_RUNTIME_DIR=str(runtime), XDG_STATE_HOME=str(tmp / "state"),
                   ASTER_DCONSOLE_SOCKET=address, ASTER_ISOLATED_NIRI="0",
                   QT_QPA_PLATFORM="offscreen", QT_QUICK_BACKEND="software")
        env.pop("QT_QPA_PLATFORMTHEME", None)
        env.pop("QT_QPA_PLATFORMTHEME_QT6", None)
        process = subprocess.Popen(["quickshell", "--path", str(tmp)], env=env,
                                   stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        output = []
        def read():
            for line in process.stdout:
                output.append(line)
        reader = threading.Thread(target=read, daemon=True)
        reader.start()
        deadline = time.monotonic() + 10
        try:
            while time.monotonic() < deadline and process.poll() is None:
                if any("ASTER_IPC_TEST_OK" in line for line in output):
                    break
                time.sleep(0.05)
        finally:
            process.terminate()
            process.wait(timeout=5)
            server.close()
            reader.join(timeout=1)
        if not any("ASTER_IPC_TEST_OK" in line for line in output):
            raise SystemExit("Actions: " + repr(actions) + "\n" + ("".join(output) or "No IPC response"))
        assert {"session.active", "library.detail", "library.list"} <= set(actions), actions
        print("Dconsole IPC integration OK")


if __name__ == "__main__":
    main()
