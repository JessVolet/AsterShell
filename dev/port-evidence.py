#!/usr/bin/env python3
"""Build a review aid for the Dux port from the current source tree."""
import argparse
import json
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
SHELL = ROOT / "quickshell"
MAP = ROOT / "docs/dux-port-map.md"
OUTPUT = ROOT / "docs/dux-port-evidence.json"

# These are flow-level checks. A passing flow does not prove every line of a file.
CHECKS = (
    ("Services/secure-lock/", ["tests/pam_integration.py", "tests/lock_gamepad_integration.py"]),
    ("Services/Lock/", ["tests/sleep_lock_dbus_test.py"]),
    ("Services/sleep_lock.py", ["tests/sleep_lock_test.py"]),
    ("Modules/Lock/", ["tests/quick/tst_lock_keyboard.qml", "dev/visual-check/run.sh"]),
    ("Modules/Game/", ["tests/game_capture_smoke.py", "dev/visual-check/run.sh"]),
    ("Widgets/SessionOverlay.qml", ["tests/game_capture_smoke.py", "dev/visual-check/run.sh"]),
    ("Modules/Library/", ["tests/library_controller_smoke.py", "tests/library_manager_ipc_test.py",
                          "tests/real_library_integration.py"]),
    ("Services/Artwork/", ["tests/render_library_artwork_test.py", "tests/library_collage_test.py"]),
    ("Services/render_library_artwork.py", ["tests/render_library_artwork_test.py"]),
    ("Services/generate_library_collage.py", ["tests/library_collage_test.py"]),
    ("Modules/Home/", ["tests/home_controller_smoke.py", "tests/home-layout.test.cjs",
                       "tests/quick/tst_element_edit.qml"]),
    ("Services/HomeLayout.js", ["tests/home-layout.test.cjs"]),
    ("Services/GridLayout.js", ["tests/layout.test.cjs"]),
    ("Services/CardLayout.js", ["tests/card-layout.test.cjs"]),
    ("Services/Settings/", ["tests/state_migration_smoke.py"]),
    ("Services/dux/", ["tests/dux_theme_smoke.py", "dev/visual-check/run.sh"]),
    ("Services/Theme/", ["tests/palette_controller_smoke.py", "tests/dux_theme_smoke.py"]),
    ("Services/Dconsole/", ["tests/dconsole_ipc_test.py", "tests/real_library_integration.py"]),
    ("Services/Input/", ["tests/gamepad_pipeline_smoke.py", "tests/gamepad_navigation_test.py"]),
    ("Modules/ShellPanels.qml", ["tests/navigation_smoke.py", "dev/visual-check/run.sh"]),
    ("Modules/SystemCenter/", ["tests/system_center_smoke.py"]),
    ("Modules/Island/", ["tests/state_panel_smoke.py", "dev/visual-check/run.sh"]),
    ("Modules/Media/", ["tests/state_panel_smoke.py", "dev/visual-check/run.sh"]),
    ("Common/PanelNavigation.qml", ["tests/quick/tst_panel_navigation.qml", "tests/navigation_smoke.py"]),
    ("Common/", ["tests/navigation_smoke.py"]),
    ("Motion/", ["tests/frame.test.cjs", "tests/viewport-motion.test.cjs"]),
    ("Services/System/", ["tests/state_panel_smoke.py", "tests/notification_integration.py"]),
    ("Services/Updates/", ["tests/shell_installer_test.py"]),
    ("Services/check_shell_release.py", ["tests/check_shell_release_test.py"]),
    ("Services/install_shell_update.py", ["tests/shell_installer_test.py"]),
    ("Services/gamepad", ["tests/gamepad_navigation_test.py"]),
    ("Services/", ["tests/viewport-motion.test.cjs", "tests/design.test.cjs"]),
    ("Widgets/GameCover.qml", ["tests/quick/tst_cover.qml"]),
    ("Widgets/TouchSlider.qml", ["tests/system_center_smoke.py"]),
    ("Widgets/UnlockControl.qml", ["tests/quick/tst_unlock.qml"]),
    ("Widgets/", ["tests/dux_theme_smoke.py", "dev/visual-check/run.sh"]),
    ("SessionWindow.qml", ["tests/navigation_smoke.py", "dev/visual-check/run.sh"]),
    ("shell.qml", ["dev/visual-check/run.sh"]),
    ("Examples/", ["tests/home_controller_smoke.py"]),
)


def checks_for(name):
    candidates = [(len(prefix), checks) for prefix, checks in CHECKS if name.startswith(prefix)]
    if not candidates:
        raise ValueError(f"Sin verificación asignada: {name}")
    checks = max(candidates, key=lambda item: item[0])[1]
    for check in checks:
        if not (ROOT / check).is_file():
            raise ValueError(f"Verificación inexistente para {name}: {check}")
    return checks


def build():
    decisions = {}
    for name, fields in re.findall(r"^\| `([^`]+\.(?:qml|js|py))` \| ([^\n]+)", MAP.read_text(), re.M):
        decisions.setdefault(name, fields.rstrip(" |").split(" | "))
    paths = sorted(p for p in SHELL.rglob("*") if p.suffix in {".qml", ".js", ".py"}
                   and "DCommon" not in p.parts and "__pycache__" not in p.parts)
    sources = {str(p.relative_to(SHELL)): p.read_text() for p in paths}
    state = (SHELL / "Services/Settings/StateStore.qml").read_text()
    keys = set(re.findall(r"property (?:bool|string|int|real) (\w+):", state)) - {"ready"}
    records = {}
    for name, source in sources.items():
        if name not in decisions:
            raise ValueError(f"Sin decisión: {name}")
        dependencies, consumers = [], []
        for other, text in sources.items():
            if name == other:
                continue
            path = Path(other)
            if path.suffix == ".qml" and path.stem[0].isupper():
                # QML type use, including qualified types and property declarations.
                pattern = rf"\b{re.escape(path.stem)}\s*(?:\{{|\w+\s*[:;])"
            else:
                pattern = re.escape(path.name)
            if re.search(pattern, source):
                dependencies.append(other)
            own = Path(name)
            own_pattern = (rf"\b{re.escape(own.stem)}\s*(?:\{{|\w+\s*[:;])"
                           if own.suffix == ".qml" and own.stem[0].isupper() else re.escape(own.name))
            if re.search(own_pattern, text):
                consumers.append(other)
        referenced = sorted(key for key in keys if re.search(
            rf"\b(?:preferences|prefs|store|settings)\.{re.escape(key)}\b", source))
        if name == "Services/Settings/StateStore.qml":
            referenced = sorted(keys)
        checks = checks_for(name)
        if not checks:
            raise ValueError(f"Sin pruebas existentes asignadas: {name}")
        records[name] = {
            "inventory_fields": decisions[name],
            "nominal_dependencies": dependencies,
            "nominal_consumers": consumers,
            "direct_persistent_keys": referenced,
            "flow_checks": checks,
        }
    return {"note": "Referencias nominales y claves directas; los consumidores dinámicos y el estado inyectado requieren revisión del contrato. Las pruebas son de flujo.",
            "files": records}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--write", action="store_true")
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--file")
    args = parser.parse_args()
    report = build()
    if args.file:
        print(json.dumps(report["files"][args.file], ensure_ascii=False, indent=2))
        return
    text = json.dumps(report, ensure_ascii=False, indent=2) + "\n"
    if args.write:
        OUTPUT.write_text(text)
    elif args.check:
        if not OUTPUT.exists() or OUTPUT.read_text() != text:
            raise SystemExit("Regenera el inventario con python3 dev/port-evidence.py --write")
    else:
        print(text, end="")


if __name__ == "__main__":
    main()
