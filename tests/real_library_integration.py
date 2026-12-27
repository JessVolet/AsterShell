#!/usr/bin/env python3
"""Exercise the real daemon and QML client in an isolated Linux sandbox."""
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]


def inside(directory, daemon, quickshell):
    root = Path(directory)
    for name in ("config/dconsole", "data", "cache", "state", "runtime", "roms"):
        (root / name).mkdir(parents=True, exist_ok=True)
    (root / "runtime").chmod(0o700)
    (root / "roms" / "Fixture.nes").write_bytes(b"NES\x1a" + bytes(16384))
    sock = root / "runtime/dconsole.sock"
    config = {
        "ipc": {"socket_path": str(sock)},
        "db": {"path": str(root / "data/library.db")},
        "gamepad": {"auto_sleep_minutes": 0},
        "hooks": [{"name": "fixture", "argv": ["/usr/bin/true"],
                   "interval_sec": 604800, "timeout_sec": 10},
                  {"name": "slow", "argv": ["/usr/bin/sleep", "20"],
                   "interval_sec": 604800, "timeout_sec": 30}],
        "capture": {"output_dir": str(root / "data"), "screenshot_dir": str(root / "data")},
        "social": {"now_playing": {"enabled": False}},
    }
    (root / "config/dconsole/config.json").write_text(json.dumps(config))
    # No host display, session bus, credentials, or input devices are available.
    env = {k: v for k, v in os.environ.items() if k in ("PATH", "LD_LIBRARY_PATH", "LANG")}
    env.update(HOME=str(root), XDG_CONFIG_HOME=str(root / "config"),
               XDG_DATA_HOME=str(root / "data"), XDG_CACHE_HOME=str(root / "cache"),
               XDG_STATE_HOME=str(root / "state"), XDG_RUNTIME_DIR=str(root / "runtime"),
               ASTER_DCONSOLE_SOCKET=str(sock), ASTER_ISOLATED_NIRI="1",
               QT_QPA_PLATFORM="offscreen", QT_QUICK_BACKEND="software",
               QT_QPA_PLATFORMTHEME="generic",
               DBUS_SESSION_BUS_ADDRESS="unix:path=/nonexistent",
               DBUS_SYSTEM_BUS_ADDRESS="unix:path=/nonexistent")
    (root / "Services").symlink_to(ROOT / "quickshell/Services", target_is_directory=True)
    (root / "Modules").symlink_to(ROOT / "quickshell/Modules", target_is_directory=True)
    qml = r'''import Quickshell
import QtQuick
import "./Services/Dconsole" as Dcon
import "./Modules/Library" as Library
ShellRoot {
    Library.LibraryController { id: library; backend: client }
    Dcon.DconsoleClient {
        id: client
        property string expected: ""
        property int stage: 0
        property int gameId: 0
        property string cancelId: ""
        property bool runCanceled: false
        property bool cancelAccepted: false
        Timer {
            id: cancelTimer
            interval: 300
            onTriggered: client.cancelId=client.request("hooks.cancel", {name:"slow"})
        }
        function next(action, fields) { expected=request(action, fields) }
        function fail(reason) { console.warn("REAL_LIBRARY_FAIL " + reason); Qt.quit() }
        function finishCancel() {
            if (runCanceled && cancelAccepted) { stage=11; next("hooks.status", {name:"slow"}) }
        }
        onConnectedChanged: if (connected) next("library.set_rom_dirs", {
            rom_dirs:[{path:ROOT+"/roms",console:"nes",launch_cmd:"/usr/bin/true"}]
        })
        onResponseReceived: function(id, action, data, error) {
            if (stage === 10 && id === cancelId) {
                if (error || !data || !data.cancel_requested) { fail("cancel rejected: "+error); return }
                cancelAccepted=true; finishCancel(); return
            }
            if (stage === 10 && id === expected) {
                if (!error || !error.includes("cancel")) { fail("run was not canceled: "+error); return }
                runCanceled=true; finishCancel(); return
            }
            if (id !== expected) return
            if (error) { fail(action+": "+error); return }
            if (stage === 0) { stage++; next("library.sync", {sources:["emu"]}) }
            else if (stage === 1) { stage++; next("library.list", {source:"emu"}) }
            else if (stage === 2) {
                if (!data.games || !data.games.length) { fail("empty ROM catalog"); return }
                stage++; gameId=data.games[0].id
                next("library.add_custom", {title:"Launch fixture", launch_uri:"/usr/bin/true", platform:"PC"})
            } else if (stage === 3) {
                if (!data || !data.id) { fail("missing custom game"); return }
                stage++; gameId=data.id; library.selected=data; library.favorite(); expected=library.favoriteRequest
            } else if (stage === 4) { stage++; next("library.detail", {game_id:gameId}) }
            else if (stage === 5) {
                if (!data.game || !data.game.is_favorite) { fail("favorite not persisted"); return }
                stage++; library.launch(); expected="aster-"+client.sequence
            } else if (stage === 6) { stage++; next("library.detail", {game_id:gameId}) }
            else if (stage === 7) {
                if (!data.game || !data.game.last_played_at) { fail("launch not recorded"); return }
                stage++; next("hooks.list")
            } else if (stage === 8) {
                if (!Array.isArray(data) || data.length !== 2 || data[0].name !== "fixture" || data[0].argv) {
                    fail("invalid or unsafe hook status"); return
                }
                stage++; next("hooks.run", {name:"fixture"})
            } else if (stage === 9) {
                if (!data || data.name !== "fixture" || data.runs < 1) { fail("hook not executed"); return }
                stage++; next("hooks.run", {name:"slow"}); cancelTimer.start()
            } else if (stage === 11) {
                if (!data || data.name !== "slow" || data.running) { fail("hook still running"); return }
                console.warn("REAL_LIBRARY_OK"); Qt.quit()
            }
        }
    }
}
'''.replace("ROOT", json.dumps(str(root)))
    (root / "shell.qml").write_text(qml)
    with (root / "daemon.log").open("w") as log:
        process = subprocess.Popen([daemon, "daemon"], env=env, stdout=log, stderr=log)
        try:
            deadline = time.monotonic() + 12
            while not sock.exists() and process.poll() is None and time.monotonic() < deadline:
                time.sleep(0.05)
            if not sock.exists():
                raise RuntimeError("Dconsole no inició: " + (root / "daemon.log").read_text()[-3000:])
            result = subprocess.run([quickshell, "--path", str(root)], env=env,
                                    stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                    text=True, timeout=35)
            if result.returncode or "REAL_LIBRARY_OK" not in result.stdout:
                raise RuntimeError(result.stdout[-4000:] + "\n" + (root / "daemon.log").read_text()[-2000:])
            print("Biblioteca QML y Dconsole real OK", flush=True)
        finally:
            process.terminate()
            try:
                process.wait(timeout=5)
            except subprocess.TimeoutExpired:
                process.kill()
                process.wait()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--inside")
    parser.add_argument("--daemon", default=os.environ.get("DCONSOLE", "dconsole"))
    parser.add_argument("--quickshell", default=os.environ.get("QUICKSHELL", "quickshell"))
    args = parser.parse_args()
    if args.inside:
        inside(args.inside, args.daemon, args.quickshell)
        return
    daemon, quickshell = shutil.which(args.daemon), shutil.which(args.quickshell)
    if not daemon or not quickshell or not shutil.which("bwrap"):
        raise SystemExit("Se requieren bwrap, Dconsole y Quickshell o el adaptador qs de V-Shell.")
    with tempfile.TemporaryDirectory(prefix="aster-real-library-") as directory:
        command = ["bwrap", "--unshare-net", "--ro-bind", "/", "/", "--dev", "/dev",
                   "--proc", "/proc", "--bind", directory, directory, "--",
                   sys.executable, str(Path(__file__).resolve()), "--inside", directory,
                   "--daemon", daemon, "--quickshell", quickshell]
        subprocess.run(command, check=True)


if __name__ == "__main__":
    main()
