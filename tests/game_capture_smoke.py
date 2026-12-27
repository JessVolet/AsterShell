#!/usr/bin/env python3
"""Verify capture routing without accessing a compositor or taking screenshots."""
import os
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
QML = r'''
import QtQuick
import Quickshell
import "./Services/System" as System

FloatingWindow {
    implicitWidth: 320
    implicitHeight: 180
    QtObject {
        id: backend
        property bool connected: true
        property string lastAction: ""
        signal completed(string action, var data, string error)
        function request(action) {
            lastAction = action
            if (action === "compositor.state") completed(action, {windows: []}, "")
            else completed(action, {}, "")
        }
    }
    System.GameCapture {
        id: capture
        backend: backend
        property string lastNotice: ""
        onNotice: function(message) { lastNotice = message }
    }
    Timer {
        interval: 100; running: true
        onTriggered: capture.request()
    }
    Timer {
        interval: 800; running: true
        onTriggered: {
            if (backend.lastAction !== "capture.screenshot" || capture.lastNotice !== "Captura guardada")
                console.warn("CAPTURE_FAIL", "normal")
            capture.isolated = true
            capture.request()
        }
    }
    Timer {
        interval: 1500; running: true
        onTriggered: {
            if (backend.lastAction !== "compositor.state" || capture.pending ||
                !capture.lastNotice.includes("No hay una ventana"))
                console.warn("CAPTURE_FAIL", "isolated")
            backend.connected = false
            capture.request()
        }
    }
    Timer {
        interval: 2200; running: true
        onTriggered: {
            if (capture.lastNotice !== "Dconsole no está conectado.")
                console.warn("CAPTURE_FAIL", "disconnected")
            else console.warn("CAPTURE_OK")
            Qt.quit()
        }
    }
}
'''
with tempfile.TemporaryDirectory(prefix="aster-capture-") as tmp:
    base = Path(tmp)
    runtime = base / "runtime"
    runtime.mkdir(mode=0o700)
    (base / "Services").symlink_to(ROOT / "quickshell/Services", target_is_directory=True)
    (base / "shell.qml").write_text(QML)
    env = dict(os.environ, XDG_RUNTIME_DIR=str(runtime), QT_QPA_PLATFORM="offscreen",
               QT_QUICK_BACKEND="software")
    result = subprocess.run(["quickshell", "--path", str(base)], env=env,
                            capture_output=True, text=True, timeout=10)
    output = result.stdout + result.stderr
    if result.returncode or "CAPTURE_OK" not in output or any(
            error in output for error in ("CAPTURE_FAIL", "TypeError:", "ReferenceError:",
                                          "Unable to assign", "Failed to load configuration")):
        raise SystemExit(output)
    print("Game capture routing OK")
