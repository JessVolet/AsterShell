"""Check that paired visual runs actually show their different wallpapers."""
import argparse
from pathlib import Path
from PIL import Image, ImageChops, ImageStat

parser = argparse.ArgumentParser()
parser.add_argument("light", type=Path)
parser.add_argument("dark", type=Path)
args = parser.parse_args()
light = sorted(args.light.glob("*-light/home.png"))
if not light:
    raise SystemExit("No hay capturas claras para comparar")
for path in light:
    dark = args.dark / (path.parent.name.removesuffix("-light") + "-dark") / "home.png"
    with Image.open(path) as a, Image.open(dark) as b:
        if a.size != b.size:
            raise SystemExit(f"Resoluciones distintas: {path} y {dark}")
        difference = ImageChops.difference(a.convert("RGB"), b.convert("RGB"))
        mean = sum(ImageStat.Stat(difference).mean) / 3
        if mean < 8:
            raise SystemExit(f"El fondo apenas cambia en {path} ({mean:.1f})")
        print(f"OK {path.parent.name}: diferencia media {mean:.1f}")
