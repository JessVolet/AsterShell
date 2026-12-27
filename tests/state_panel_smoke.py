#!/usr/bin/env python3
"""Check the opt-in QML state adapter against a private in-memory panel."""
import importlib.util
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import threading

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("state_panel", ROOT / "dev/state-panel/server.py")
panel = importlib.util.module_from_spec(spec)
sys.modules[spec.name] = panel
spec.loader.exec_module(panel)

QML = r'''
import QtQuick
import Quickshell
import "file:ROOT/quickshell/Services/System" as Sys
FloatingWindow {
    implicitWidth: 640; implicitHeight: 480
    Sys.StatePanelClient { id: client; baseUrl: "http://127.0.0.1:PORT" }
    Sys.SystemData { id: data; simulator: client }
    Sys.NetworkControl { id: network; simulator: client }
    Timer {
        interval: 200; repeat: true; running: true
        property int step: 0
        onTriggered: {
            step++
            if (step === 1) {
                client.post("/api/notifications", {summary:"Prueba", body:"Estado"})
                data.setVolume(0.23)
            }
            if (client.snapshot && client.snapshot.notifications.count === 1 &&
                Math.abs(data.volume-0.23) < 0.001 && network.wifiState === "enabled") {
                console.warn("STATE_PANEL_SMOKE_OK")
                Qt.quit()
            }
            if (step > 25) { console.warn("STATE_PANEL_SMOKE_TIMEOUT"); Qt.quit() }
        }
    }
}
'''

def main():
    state = panel.PanelState(port=0)
    server = panel.build_http_server(0, state)
    state.http_port = server.server_address[1]
    thread = threading.Thread(target=server.serve_forever, daemon=True)
    thread.start()
    try:
        with tempfile.TemporaryDirectory(prefix="aster-panel-test-") as tmp:
            base = Path(tmp)
            runtime = base / "runtime"
            runtime.mkdir(mode=0o700)
            (base / "shell.qml").write_text(QML.replace("ROOT", str(ROOT)).replace("PORT", str(state.http_port)))
            env = dict(os.environ, XDG_RUNTIME_DIR=str(runtime), XDG_CONFIG_HOME=str(base / "config"),
                       QT_QPA_PLATFORM="offscreen", QT_QUICK_BACKEND="software",
                       DBUS_SYSTEM_BUS_ADDRESS="unix:path="+str(base / "no-system-bus"),
                       DBUS_SESSION_BUS_ADDRESS="unix:path="+str(base / "no-session-bus"))
            proc = subprocess.run(["quickshell", "--path", str(base)], env=env, stdout=subprocess.PIPE,
                                  stderr=subprocess.STDOUT, text=True, timeout=12)
            if "STATE_PANEL_SMOKE_OK" not in proc.stdout or any(s in proc.stdout for s in
                    ("TypeError:", "ReferenceError:", "Unable to assign", "Failed to load configuration")):
                raise SystemExit(proc.stdout)
            print("State panel QML adapter OK")
    finally:
        server.shutdown()
        server.server_close()
        thread.join()

if __name__ == "__main__":
    main()
