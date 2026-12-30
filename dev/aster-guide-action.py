#!/usr/bin/env python3
"""Route Guide back to Aster from external applications."""

import json
import os
from pathlib import Path
import subprocess
import sys


def should_return(window):
    return not window or window.get("app_id") != "dev.aster.shell"


def shell_command(env, action):
    binary = str(Path.home() / "AsterShell/core/bin/vshell")
    runtime = Path(env.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}"))
    for config in (runtime / "vshell-shell").glob("*"):
        if not config.is_dir():
            continue
        base = [binary, "qs", "-p", str(config), "ipc", "call", "vshell"]
        try:
            probe = subprocess.run(base + ["state"], env=env, capture_output=True, timeout=3)
            if probe.returncode == 0:
                return subprocess.run(base + [action], env=env, timeout=4).returncode
        except (OSError, subprocess.SubprocessError):
            continue
    return 1


def main():
    env = os.environ.copy()
    if not env.get("NIRI_SOCKET"):
        sockets = list(Path(env.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}")).glob("niri*.sock"))
        if len(sockets) == 1:
            env["NIRI_SOCKET"] = str(sockets[0])
    try:
        window = json.loads(subprocess.check_output(
            ["niri", "msg", "--json", "focused-window"], env=env, text=True, timeout=4
        ))
    except (OSError, ValueError, subprocess.SubprocessError):
        window = None
    if should_return(window):
        shell_command(env, "close")
        windows = json.loads(subprocess.check_output(
            ["niri", "msg", "--json", "windows"], env=env, text=True, timeout=4
        ))
        shell = next((w for w in windows if w.get("app_id") == "dev.aster.shell"), None)
        if shell:
            subprocess.run(["niri", "msg", "action", "focus-window", "--id", str(shell["id"])],
                           env=env, check=True, timeout=4)
        else:
            subprocess.run(["niri", "msg", "action", "focus-workspace", "inicio"],
                           env=env, check=True, timeout=4)
        return 0
    return shell_command(env, "toggle")


if __name__ == "__main__":
    sys.exit(main())
