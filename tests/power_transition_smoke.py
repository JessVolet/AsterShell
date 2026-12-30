#!/usr/bin/env python3
"""Exercise presentation with a fake systemctl, without changing host power."""
import os
from pathlib import Path
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
qml = '''
import QtQuick
import Quickshell
import "./Power" as Power
FloatingWindow {
    implicitWidth: 200; implicitHeight: 100
    QtObject { id: prefs; property bool reduceMotion: true }
    Power.PowerTransition { id: power; preferences: prefs }
    Timer {
        interval: 100; running: true; repeat: true
        property int step: 0
        onTriggered: {
            ++step
            if (step === 1) power.request("suspend")
            if (step === 2) power.sleeping=true
            if (step === 3) power.sleeping=false
            if (step === 5) {
                console.warn(power.phase === "" && power.progress === 0 ? "POWER_OK" : "POWER_FAIL")
                Qt.quit()
            }
        }
    }
}
'''
with tempfile.TemporaryDirectory(prefix="aster-power-") as tmp:
    base = Path(tmp)
    (base / "Power").symlink_to(root / "quickshell/Services/Power", target_is_directory=True)
    (base / "shell.qml").write_text(qml)
    (base / "systemctl").write_text('#!/bin/sh\necho "$1" >> "$POWER_CALLS"\n')
    (base / "systemctl").chmod(0o700)
    runtime = base / "runtime"
    runtime.mkdir(mode=0o700)
    env = dict(os.environ, PATH=str(base)+os.pathsep+os.environ["PATH"],
               XDG_RUNTIME_DIR=str(runtime), POWER_CALLS=str(base/"calls"),
               QT_QPA_PLATFORM="offscreen", QT_QUICK_BACKEND="software")
    run = subprocess.run(["quickshell", "--path", str(base)], env=env,
                         capture_output=True, text=True, timeout=10)
    output = run.stdout + run.stderr
    calls = (base/"calls").read_text().strip() if (base/"calls").exists() else ""
    if run.returncode or "POWER_OK" not in output or calls != "suspend":
        raise SystemExit(output + "\nCalls: " + calls)
    print("Power transition OK")
