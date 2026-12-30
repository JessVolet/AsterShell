#!/usr/bin/env python3
"""Return to Aster when the last window on an app workspace closes."""

import json
import os
import subprocess
import sys
import time


def niri(*args):
    return subprocess.check_output(["niri", "msg", *args], timeout=4, text=True)


def return_target(closed_workspace, workspaces, windows):
    focused = next((w for w in workspaces if w.get("is_focused")), {})
    if focused.get("id") != closed_workspace or focused.get("name") not in ("apps", "steam-bp"):
        return None
    if any(w.get("workspace_id") == closed_workspace for w in windows):
        return None
    return "inicio" if any(w.get("name") == "inicio" for w in workspaces) else None


def return_to_aster():
    windows = json.loads(niri("--json", "windows"))
    shell = next((w for w in windows if w.get("app_id") == "dev.aster.shell"), None)
    if shell:
        niri("action", "focus-window", "--id", str(shell["id"]))
    else:
        niri("action", "focus-workspace", "inicio")


def monitor():
    windows = {}
    with subprocess.Popen(["niri", "msg", "--json", "event-stream"], stdout=subprocess.PIPE,
                          text=True) as stream:
        for line in stream.stdout:
            event = json.loads(line)
            if "WindowsChanged" in event:
                windows = {w["id"]: w for w in event["WindowsChanged"]["windows"]}
            elif "WindowOpenedOrChanged" in event:
                window = event["WindowOpenedOrChanged"]["window"]
                windows[window["id"]] = window
            elif "WindowClosed" in event:
                window = windows.pop(event["WindowClosed"]["id"], None)
                if not window or window.get("workspace_id") is None:
                    continue
                spaces = json.loads(niri("--json", "workspaces"))
                current = json.loads(niri("--json", "windows"))
                target = return_target(window["workspace_id"], spaces, current)
                if target:
                    return_to_aster()


def main():
    if not os.environ.get("NIRI_SOCKET"):
        print("NIRI_SOCKET no está disponible", file=sys.stderr)
        return 1
    while True:
        try:
            monitor()
        except (OSError, ValueError, subprocess.SubprocessError) as error:
            print(f"Aster workspace return: {error}", file=sys.stderr, flush=True)
        time.sleep(2)


if __name__ == "__main__":
    if sys.argv[1:] == ["--return"]:
        return_to_aster()
    else:
        sys.exit(main())
