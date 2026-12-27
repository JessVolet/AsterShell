#!/usr/bin/env python3
"""Exercise the lock's PAM conversation using private permit/deny policies."""
import os
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def main():
    with tempfile.TemporaryDirectory(prefix="aster-pam-") as directory:
        root = Path(directory)
        runtime = root / "runtime"
        runtime.mkdir(mode=0o700)
        for policy, module in (("allow", "pam_permit.so"), ("deny", "pam_deny.so")):
            folder = root / policy
            folder.mkdir()
            (folder / "login").write_text(f"auth required {module}\n")
        (root / "LockAuthenticator.qml").symlink_to(
            ROOT / "quickshell/Services/secure-lock/LockAuthenticator.qml")
        (root / "shell.qml").write_text("""
import Quickshell
import QtQuick
ShellRoot {
    id: root
    property bool denied: false
    LockAuthenticator {
        id: deny
        configDirectory: DENY
        onSucceeded: console.warn("PAM_TEST_UNEXPECTED_SUCCESS")
        onFeedbackChanged: {
            if (feedback.length && !busy) {
                root.denied=true
                allow.submit("test response")
            }
        }
    }
    LockAuthenticator {
        id: allow
        configDirectory: ALLOW
        onSucceeded: {
            if (root.denied && authenticated) console.warn("PAM_TEST_OK")
            Qt.quit()
        }
    }
    Component.onCompleted: deny.submit("test response")
    Timer { interval: 10000; running: true; onTriggered: Qt.quit() }
}
""".replace("DENY", repr(str(root / "deny"))).replace("ALLOW", repr(str(root / "allow"))))
        env = dict(os.environ, XDG_RUNTIME_DIR=str(runtime), QT_QPA_PLATFORM="offscreen",
                   QT_QPA_PLATFORMTHEME="generic", QT_QUICK_BACKEND="software")
        env.pop("WAYLAND_DISPLAY", None)
        env.pop("DISPLAY", None)
        result = subprocess.run([os.environ.get("QUICKSHELL", "quickshell"), "--path", str(root)],
                                env=env, capture_output=True, text=True, timeout=15)
        output = result.stdout + result.stderr
        if result.returncode or "PAM_TEST_OK" not in output or "PAM_TEST_UNEXPECTED_SUCCESS" in output:
            raise SystemExit(output)
        print("PAM aislado, rechazo y aceptación OK")


if __name__ == "__main__":
    main()
