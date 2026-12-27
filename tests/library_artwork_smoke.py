#!/usr/bin/env python3
"""Check that library row artwork is visible with the software renderer."""
import os
from pathlib import Path
import subprocess
import tempfile
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]

with tempfile.TemporaryDirectory(prefix="aster-art-") as tmp:
    base = Path(tmp)
    runtime = base / "runtime"
    runtime.mkdir(mode=0o700)
    for directory in ("Modules", "Services", "Widgets", "DCommon"):
        (base / directory).symlink_to(ROOT / "quickshell" / directory, target_is_directory=True)
    Image.new("RGB", (400, 600), "#ef1010").save(base / "cover.png")
    qml = '''
import QtQuick
import Quickshell
import "./Modules/Library" as Library
FloatingWindow {
    implicitWidth: 500; implicitHeight: 350
    Item {
        id: scene
        anchors.fill: parent
        Library.LibraryBrowserLists {
            anchors.fill: parent
            theme: ({colors:{surface:"#202020", primary:"#ffffff", primary_container:"#303030",
                on_primary_container:"#ffffff", on_surface:"#ffffff", on_surface_variant:"#dddddd"}})
            folders: []
            games: [{id:1,title:"Artwork"}]
            platformArtFor: function(folder) { return "" }
            coverFor: function(game) { return COVER }
            settingsFor: function(game) { return {iconSize:72,iconFit:"cover"} }
            railHeight: 0; listTop: 20; listWidth: 480; listHeight: 300
            focusZone: 1
        }
        Timer {
            interval: 900; running: true
            onTriggered: scene.grabToImage(function(result) {
                result.saveToFile(OUTPUT)
                Qt.quit()
            })
        }
    }
}
'''.replace("COVER", repr((base / "cover.png").as_uri())).replace("OUTPUT", repr(str(base / "shot.png")))
    (base / "shell.qml").write_text(qml)
    env = dict(os.environ, XDG_RUNTIME_DIR=str(runtime), QT_QPA_PLATFORM="offscreen",
               QT_QUICK_BACKEND="software")
    result = subprocess.run(["quickshell", "--path", str(base)], env=env,
                            capture_output=True, text=True, timeout=10)
    if result.returncode or not (base / "shot.png").exists():
        raise RuntimeError(result.stdout + result.stderr)
    with Image.open(base / "shot.png") as shot:
        r, g, b = shot.convert("RGB").getpixel((35, 55))
        if not (r > 200 and g < 60 and b < 60):
            raise RuntimeError("Library row artwork was not rendered: " + result.stderr)
print("Library artwork rendering OK")
