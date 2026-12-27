import json
import os
import sys
from pathlib import Path
from PIL import Image

root = Path(sys.argv[1])
assert (root / "case-ok").is_file(), "El caso de Niri terminó antes de completar sus pruebas"
if os.environ.get("ASTER_VISUAL_LOCK_TEST") == "1":
    assert json.loads((root / "lock-state.json").read_text())["locked"], "Wayland no confirmó el bloqueo"
width, height = map(int, sys.argv[2:4])
outputs = json.loads((root / "outputs.json").read_text())
logical = outputs["winit"]["logical"]
assert (logical["width"], logical["height"]) == (width, height), logical
state = json.loads((root / "state.json").read_text())
assert state["connected"] and state["supervisor"] and state["layer"], state
overlay = json.loads((root / "overlay-state.json").read_text())
assert overlay["overlay"], overlay
if os.environ.get("ASTER_VISUAL_REAL_DCONSOLE") == "1":
    session = json.loads((root / "real-session.json").read_text())
    assert session["active"] and session["session"]["title"] == "Aster · Juego de prueba", session
    assert overlay["sessionTitle"] == session["session"]["title"], overlay
    assert overlay["overlayBackend"], overlay
    layers = json.loads((root / "overlay-layers.json").read_text())
    assert any(layer.get("namespace") == "aster-game-overlay" for layer in layers), layers
    snapshot = json.loads((root / "game-compositor.json").read_text())
    assert any(w.get("is_active_game") and w.get("title") == session["session"]["title"]
               for w in snapshot["windows"]), snapshot
    capture_state = json.loads((root / "capture-state.json").read_text())
    assert not capture_state["overlay"] and not capture_state["overlayBackend"], capture_state
    captures = list((root / "captures").glob("*.png"))
    assert captures, "Falta la captura del juego"
    for capture in captures:
        with Image.open(capture) as image:
            assert image.size == (width, height), image.size
            image.verify()
    assert not json.loads((root / "stopped-session.json").read_text())["active"]
    windows = json.loads((root / "focused-game.json").read_text())
    assert any(w.get("title") == session["session"]["title"] and w.get("is_focused") for w in windows), windows
for name, panel in (("media", "media"), ("status", "status"), ("settings", "system")):
    state = json.loads((root / f"{name}-state.json").read_text())
    assert state["panel"] == panel, state
assert json.loads((root / "edit-state.json").read_text())["editing"]
assert json.loads((root / "detail-state.json").read_text())["detail"]
assert json.loads((root / "preview-state.json").read_text())["lockPreview"]
for name in ("home", "library", "detail", "lock-preview", "overlay", "media", "status", "settings"):
    with Image.open(root / f"{name}.png") as image:
        assert image.size == (width, height), (name, image.size)
        image.verify()
