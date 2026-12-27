#!/usr/bin/env python3
"""Verify old path-keyed preferences migrate to the stable shell identity."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]
SHELL = ROOT / "quickshell"

with tempfile.TemporaryDirectory(prefix="aster-state-") as tmp:
    base = Path(tmp)
    runtime = base / "runtime"
    runtime.mkdir(mode=0o700)
    state = base / "state/quickshell/by-shell"
    old = state / hashlib.md5(str(SHELL / "shell.qml").encode()).hexdigest()
    old.mkdir(parents=True)
    (old / "preferences.json").write_text(json.dumps({
        "notesText": "migration-test", "uiScalePercent": 120, "dockJson": "[{\"label\":\"legacy\"}]",
    }))
    env = dict(os.environ, XDG_RUNTIME_DIR=str(runtime),
               XDG_STATE_HOME=str(base / "state"), XDG_CONFIG_HOME=str(base / "config"),
               XDG_CACHE_HOME=str(base / "cache"), QT_QPA_PLATFORM="offscreen",
               QT_QUICK_BACKEND="software")
    target = state / "aster-shell/preferences.json"
    with (base / "log").open("w") as log:
        process = subprocess.Popen(["quickshell", "--path", str(SHELL)], env=env,
                                   stdout=log, stderr=log)
        try:
            for _ in range(100):
                if target.exists() or process.poll() is not None:
                    break
                time.sleep(0.1)
            data = json.loads(target.read_text()) if target.exists() else {}
            if (data.get("notesText") != "migration-test" or data.get("uiScalePercent") != 120
                    or data.get("dockJson") != '[{"label":"legacy"}]'):
                raise RuntimeError((base / "log").read_text())
        finally:
            process.terminate()
            try:
                process.wait(timeout=3)
            except subprocess.TimeoutExpired:
                process.kill()
                process.wait()
print("Stable state migration OK")
