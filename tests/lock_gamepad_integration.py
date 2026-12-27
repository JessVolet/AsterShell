#!/usr/bin/env python3
"""Route private Dconsole input into the lock keyboard without locking a session."""
import json
import os
from pathlib import Path
import socket
import subprocess
import tempfile
import threading
import time

ROOT = Path(__file__).resolve().parents[1]
QML = r'''
import QtQuick
import Quickshell
import "./Services/secure-lock" as Lock

FloatingWindow {
    id: window
    implicitWidth: 960
    implicitHeight: 540
    QtObject { id: controller; signal navigation(string code) }
    Lock.LockInputClient { id: client }
    Lock.GamepadInput {
        backend: client
        active: client.connected
        onPressed: function(code) { controller.navigation(code) }
    }
    Lock.LockFace {
        anchors.fill: parent
        config: ({})
        prompt: "Contraseña"
        feedback: ""
        busy: false
        authenticated: false
        controller: controller
        onSubmitted: function(response) {
            console.warn(response === "q" ? "LOCK_PAD_OK" : "LOCK_PAD_FAIL")
            Qt.quit()
        }
    }
    Timer { interval: 8000; running: true; onTriggered: Qt.quit() }
}
'''


def main():
    with tempfile.TemporaryDirectory(prefix="aster-lock-pad-") as directory:
        root = Path(directory)
        runtime = root / "runtime"
        runtime.mkdir(mode=0o700)
        (root / "Services").symlink_to(ROOT / "quickshell/Services", target_is_directory=True)
        (root / "Modules").symlink_to(ROOT / "quickshell/Modules", target_is_directory=True)
        (root / "shell.qml").write_text(QML)
        address = str(root / "dconsole.sock")
        server = socket.socket(socket.AF_UNIX)
        server.bind(address)
        server.listen(1)
        server.settimeout(10)
        errors = []

        def serve():
            try:
                with server.accept()[0] as connection:
                    connection.settimeout(0.2)
                    try:
                        data = connection.recv(4096)
                        if data:
                            raise RuntimeError("El cliente de entrada envió una petición")
                    except socket.timeout:
                        pass
                    time.sleep(0.3)
                    codes = ["BTN_SOUTH", "BTN_SOUTH"] + ["BTN_DPAD_DOWN"] * 3
                    codes += ["BTN_DPAD_RIGHT"] * 4 + ["BTN_SOUTH", "BTN_SOUTH"]
                    for code in codes:
                        event = {"v": 1, "type": "event", "topic": "controller.input",
                                 "data": {"type": "button", "pressed": True, "code": code}}
                        connection.sendall((json.dumps(event) + "\n").encode())
                        time.sleep(0.04)
            except (OSError, RuntimeError) as error:
                errors.append(str(error))

        thread = threading.Thread(target=serve, daemon=True)
        thread.start()
        env = dict(os.environ, XDG_RUNTIME_DIR=str(runtime), ASTER_DCONSOLE_SOCKET=address,
                   QT_QPA_PLATFORM="offscreen", QT_QPA_PLATFORMTHEME="generic",
                   QT_QUICK_BACKEND="software",
                   DBUS_SESSION_BUS_ADDRESS="unix:path=" + str(root / "no-bus"))
        env.pop("WAYLAND_DISPLAY", None)
        env.pop("DISPLAY", None)
        try:
            result = subprocess.run(["quickshell", "--path", str(root)], env=env,
                                    capture_output=True, text=True, timeout=12)
        finally:
            server.close()
            thread.join(timeout=2)
        output = result.stdout + result.stderr
        if result.returncode or "LOCK_PAD_OK" not in output or errors:
            raise SystemExit(output + "\n" + repr(errors))
        print("Teclado de bloqueo mediante IPC de mando OK")


if __name__ == "__main__":
    main()
