#!/usr/bin/env python3
"""Verify Dconsole wire events reach the active QML navigation router."""
import json
import os
from pathlib import Path
import socket
import subprocess
import tempfile
import threading
import time

ROOT = Path(__file__).resolve().parents[1]
QML = r'''import QtQuick
import Quickshell
import "./Services/Dconsole" as Dcon
import "./Services/Input" as Input
ShellRoot {
    id: root
    property bool enabledInput: true
    property string panel: ""
    property bool librarySettingsOpen: false
    property bool libraryManagerOpen: false
    property bool gameOverlayOpen: false
    property bool lockPreviewOpen: false
    property bool editorOpen: false
    property bool frameEditorOpen: false
    property bool editing: false
    property string actions: ""
    function direction(x, y) { actions += "D" + x + "," + y + ";" }
    function activate(id) { actions += "A;" }
    property string selectedId: "test"
    property bool shelfFocused: false
    Dcon.DconsoleClient { id: client }
    Input.GamepadRouter {
        id: router
        shell: root
        targets: ({libraryView: {assetEditorOpen:false}})
    }
    Input.GamepadInput {
        backend: client
        active: client.connected && root.enabledInput
        onPressed: function(code) { router.press(code) }
    }
    Timer {
        interval: 800; running: client.connected
        onTriggered: root.enabledInput = false
    }
    Timer {
        interval: 1800; running: client.connected
        onTriggered: {
            if (root.actions === "D1,0;A;") console.warn("GAMEPAD_PIPELINE_OK")
            else console.warn("GAMEPAD_PIPELINE_FAIL " + root.actions)
            Qt.quit()
        }
    }
    Timer { interval: 10000; running: true; onTriggered: Qt.quit() }
}
'''


def main():
    with tempfile.TemporaryDirectory(prefix="aster-pad-") as directory:
        root = Path(directory)
        runtime = root / "runtime"
        runtime.mkdir(mode=0o700)
        (root / "Services").symlink_to(ROOT / "quickshell/Services", target_is_directory=True)
        (root / "shell.qml").write_text(QML)
        address = str(root / "daemon.sock")
        server = socket.socket(socket.AF_UNIX)
        server.bind(address)
        server.listen(1)
        errors = []

        def serve():
            try:
                with server.accept()[0] as connection:
                    first = connection.recv(65536)
                    if not first:
                        raise RuntimeError("No llegó la petición inicial")
                    def send(value):
                        connection.sendall((json.dumps(value) + "\n").encode())
                    def event(kind, code, pressed):
                        send({"v": 1, "type": "event", "topic": "controller.input",
                              "data": {"type": kind, "code": code, "pressed": pressed}})
                    event("button", "BTN_DPAD_RIGHT", True)
                    event("button", "BTN_DPAD_RIGHT", False)
                    event("axis", "BTN_SOUTH", True)
                    event("button", "BTN_SOUTH", True)
                    time.sleep(1.2)
                    event("button", "BTN_SOUTH", True)
                    time.sleep(1)
            except (OSError, RuntimeError) as error:
                errors.append(str(error))

        thread = threading.Thread(target=serve, daemon=True)
        thread.start()
        env = dict(os.environ, XDG_RUNTIME_DIR=str(runtime), ASTER_DCONSOLE_SOCKET=address,
                   QT_QPA_PLATFORM="offscreen", QT_QPA_PLATFORMTHEME="generic",
                   QT_QUICK_BACKEND="software")
        env.pop("WAYLAND_DISPLAY", None)
        env.pop("DISPLAY", None)
        try:
            result = subprocess.run([os.environ.get("QUICKSHELL", "quickshell"), "--path", str(root)],
                                    env=env, capture_output=True, text=True, timeout=15)
        finally:
            server.close()
            thread.join(timeout=2)
        output = result.stdout + result.stderr
        if result.returncode or "GAMEPAD_PIPELINE_OK" not in output or errors:
            raise SystemExit(output + "\n" + repr(errors))
        print("Entrada IPC y navegación de mando OK")


if __name__ == "__main__":
    main()
