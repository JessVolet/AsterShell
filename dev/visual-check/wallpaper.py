"""Create deterministic light/dark wallpapers for visual contrast checks."""
from pathlib import Path
import sys
from PIL import Image, ImageDraw

width, height = map(int, sys.argv[1:3])
mode, destination = sys.argv[3:5]
if mode not in ("light", "dark"):
    raise SystemExit("Usa light o dark")
top, bottom = ((244, 227, 250), (151, 211, 227)) if mode == "light" else ((20, 19, 42), (54, 28, 76))
image = Image.new("RGB", (width, height))
draw = ImageDraw.Draw(image)
for y in range(height):
    t = y / max(1, height - 1)
    color = tuple(round(a + (b - a) * t) for a, b in zip(top, bottom))
    draw.line((0, y, width, y), fill=color)
image.save(Path(destination))
