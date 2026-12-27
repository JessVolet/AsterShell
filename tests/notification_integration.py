#!/usr/bin/env python3
"""Exercise real notification delivery on a private session bus."""
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]

QML = r'''
import QtQuick
import Quickshell
import "." as Notifications

FloatingWindow {
    implicitWidth: 320
    implicitHeight: 180
    Notifications.NotificationFeed { id: feed }
    property bool dismissed: false
    Timer {
        interval: 100
        repeat: true
        running: true
        onTriggered: {
            if (!dismissed && feed.entries.length > 0) {
                const notification = feed.entries[0]
                if (notification.summary !== "Prueba Aster") {
                    console.warn("NOTIFICATION_FAIL summary")
                    Qt.quit()
                    return
                }
                dismissed = true
                feed.dismiss(notification)
            } else if (dismissed && feed.entries.length === 0) {
                console.warn("NOTIFICATION_OK")
                Qt.quit()
            }
        }
    }
}
'''


def run_private(base):
    (base / "shell.qml").write_text(QML)
    (base / "NotificationFeed.qml").symlink_to(
        ROOT / "quickshell/Services/System/NotificationFeed.qml")
    with (base / "log").open("w") as log:
        shell = subprocess.Popen(["quickshell", "--path", str(base)],
                                 stdout=log, stderr=log)
        try:
            for _ in range(100):
                if shell.poll() is not None:
                    break
                owner = subprocess.run([
                    "gdbus", "call", "--session", "--dest", "org.freedesktop.DBus",
                    "--object-path", "/org/freedesktop/DBus", "--method",
                    "org.freedesktop.DBus.NameHasOwner", "org.freedesktop.Notifications"
                ], capture_output=True, text=True, timeout=2)
                if "true" in owner.stdout:
                    break
                time.sleep(0.1)
            else:
                raise RuntimeError("Notification server did not start")
            if shell.poll() is not None:
                raise RuntimeError((base / "log").read_text())
            subprocess.run([
                "gdbus", "call", "--session", "--dest", "org.freedesktop.Notifications",
                "--object-path", "/org/freedesktop/Notifications", "--method",
                "org.freedesktop.Notifications.Notify", "Aster test", "0", "",
                "Prueba Aster", "Mensaje de prueba", "[]", "{}", "0"
            ], check=True, capture_output=True, text=True, timeout=5)
            shell.wait(timeout=10)
        finally:
            if shell.poll() is None:
                shell.terminate()
                try:
                    shell.wait(timeout=3)
                except subprocess.TimeoutExpired:
                    shell.kill()
                    shell.wait()
    output = (base / "log").read_text()
    if "NOTIFICATION_OK" not in output or "NOTIFICATION_FAIL" in output:
        raise RuntimeError(output)
    print("Private notification delivery and dismissal OK")


def check_saved_opt_in(base):
    """The real shell must start the feed from persisted settings on restart."""
    import json

    state = base / "state/quickshell/by-shell/aster-shell"
    state.mkdir(parents=True, exist_ok=True)
    (state / "preferences.json").write_text(json.dumps({"notificationServerEnabled": True}))
    env = dict(os.environ)
    env.pop("ASTER_NOTIFICATIONS", None)
    with (base / "shell-log").open("w") as log:
        shell = subprocess.Popen(["quickshell", "--path", str(ROOT / "quickshell")],
                                 env=env, stdout=log, stderr=log)
        try:
            for _ in range(100):
                if shell.poll() is not None:
                    raise RuntimeError((base / "shell-log").read_text())
                owner = subprocess.run([
                    "gdbus", "call", "--session", "--dest", "org.freedesktop.DBus",
                    "--object-path", "/org/freedesktop/DBus", "--method",
                    "org.freedesktop.DBus.NameHasOwner", "org.freedesktop.Notifications"
                ], capture_output=True, text=True, timeout=2)
                if "true" in owner.stdout:
                    break
                time.sleep(0.1)
            else:
                raise RuntimeError((base / "shell-log").read_text())
        finally:
            shell.terminate()
            try:
                shell.wait(timeout=3)
            except subprocess.TimeoutExpired:
                shell.kill()
                shell.wait()
    print("Persisted notification opt-in OK")


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "--private":
        base = Path(sys.argv[2])
        run_private(base)
        check_saved_opt_in(base)
    else:
        with tempfile.TemporaryDirectory(prefix="aster-notifications-") as tmp:
            base = Path(tmp)
            runtime = base / "runtime"
            runtime.mkdir(mode=0o700)
            env = dict(os.environ, XDG_RUNTIME_DIR=str(runtime),
                       XDG_STATE_HOME=str(base / "state"),
                       XDG_CONFIG_HOME=str(base / "config"),
                       XDG_CACHE_HOME=str(base / "cache"),
                       DBUS_SYSTEM_BUS_ADDRESS="unix:path=" + str(base / "no-system-bus"),
                       QT_QPA_PLATFORM="offscreen", QT_QUICK_BACKEND="software")
            env.pop("DBUS_SESSION_BUS_ADDRESS", None)
            config = base / "bus.conf"
            config.write_text("""<busconfig><type>session</type><listen>unix:tmpdir=/tmp</listen>
<policy context="default"><allow send_destination="*"/><allow receive_sender="*"/>
<allow own="*"/></policy></busconfig>""")
            subprocess.run(["dbus-run-session", "--config-file=" + str(config), "--", sys.executable, __file__,
                            "--private", tmp], env=env, check=True, timeout=25)
