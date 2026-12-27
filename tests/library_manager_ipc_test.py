#!/usr/bin/env python3
"""Exercise the manager against a temporary, local Dconsole protocol server."""
import json
import os
from pathlib import Path
import socket
import subprocess
import tempfile
import threading
import time

ROOT = Path(__file__).resolve().parents[1]


def main():
    with tempfile.TemporaryDirectory(prefix="aster-manager-test-") as tmp:
        root = Path(tmp)
        runtime = root / "runtime"
        runtime.mkdir(mode=0o700)
        address = str(root / "dconsole.sock")
        server = socket.socket(socket.AF_UNIX)
        server.bind(address)
        server.listen(1)
        requests = []

        def serve():
            conn, _ = server.accept()
            with conn, conn.makefile("rwb", buffering=0) as stream:
                for line in stream:
                    request = json.loads(line)
                    requests.append(request)
                    action = request["action"]
                    data = {
                        "library.get_rom_dirs": [{"path": "/games/old", "console": "nes"}],
                        "library.sync": {"upserted": 3},
                        "library.enrich_artwork": {"processed": 2, "updated_covers": 1},
                        "ra.match_roms": {"scanned": 2, "matched": 1},
                        "sgdb.status": {"configured": True},
                        "sgdb.configure": {"configured": True},
                        "library.list": {"games": []},
                    }.get(action, {})
                    stream.write((json.dumps({"v": 1, "type": "response", "id": request["id"],
                                              "ok": True, "data": data}) + "\n").encode())

        threading.Thread(target=serve, daemon=True).start()
        for directory in ("Modules", "Services", "Widgets", "DCommon", "Motion", "Common"):
            (root / directory).symlink_to(ROOT / "quickshell" / directory, target_is_directory=True)
        (root / "shell.qml").write_text(f'''import Quickshell
import QtQuick
import "./Modules/Library" as Men
import "./Services/Theme" as Sys
import "./Services/Dconsole" as Dcon
FloatingWindow {{
    implicitWidth: 900; implicitHeight: 650
    Sys.Theme {{ id: palette }}
    Dcon.DconsoleClient {{ id: client }}
    Men.LibraryManager {{ id: manager; anchors.fill: parent; theme: palette; backend: client }}
    Timer {{
        interval: 150; repeat: true; running: true
        property int step: 0
        onTriggered: {{
            if (!client.connected) return
            if (step === 0) {{ manager.start("add"); manager.go("rom"); step++ }}
            else if (step === 1 && manager.dirsLoaded) {{
                if (manager.romDirs[0].path !== "/games/old") return
                manager.run("library.set_rom_dirs", {{rom_dirs:manager.romDirs.concat([{{path:"/games/new"}}])}})
                step++
            }} else if (step === 2 && !manager.busy) {{
                manager.go("scrape"); step++
            }} else if (step === 3 && manager.sgdbState === "configured") {{
                manager.run("library.enrich_artwork", {{source:"emu",limit:50}}); step++
            }} else if (step === 4 && !manager.busy) {{
                manager.run("ra.match_roms", {{}}); step++
            }} else if (step === 5 && !manager.busy) {{
                if (manager.failed || !manager.result.includes("Asociadas")) return
                console.warn("MANAGER_TEST_OK"); step++; running=false
            }}
        }}
    }}
}}
''')
        env = dict(os.environ, XDG_RUNTIME_DIR=str(runtime), ASTER_DCONSOLE_SOCKET=address,
                   QT_QPA_PLATFORM="offscreen", QT_QUICK_BACKEND="software")
        env.pop("QT_QPA_PLATFORMTHEME", None)
        process = subprocess.Popen(["quickshell", "--path", str(root)], env=env,
                                   stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        output = []

        def read():
            output.extend(process.stdout)

        reader = threading.Thread(target=read, daemon=True)
        reader.start()
        try:
            deadline = time.monotonic() + 12
            while time.monotonic() < deadline and process.poll() is None:
                if any("MANAGER_TEST_OK" in line for line in output):
                    break
                time.sleep(0.05)
        finally:
            process.terminate()
            process.wait(timeout=5)
            server.close()
            reader.join(timeout=1)
        if not any("MANAGER_TEST_OK" in line for line in output):
            raise SystemExit("".join(output) + "\nRequests: " + repr(requests))
        actions = [r["action"] for r in requests]
        assert actions.index("library.set_rom_dirs") < actions.index("library.sync") < actions.index("library.enrich_artwork") < actions.index("ra.match_roms")
        saved = next(r for r in requests if r["action"] == "library.set_rom_dirs")
        assert [d["path"] for d in saved["rom_dirs"]] == ["/games/old", "/games/new"]
        scrape = next(r for r in requests if r["action"] == "library.enrich_artwork")
        assert scrape["source"] == "emu" and scrape["limit"] == 50
        assert actions.index("sgdb.status") < actions.index("library.enrich_artwork")
        assert not any("api_key" in r for r in requests)
        print("Library manager IPC OK")


if __name__ == "__main__":
    main()
