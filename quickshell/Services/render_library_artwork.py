"""Render a local collage at its physical display size with a smooth alpha mask."""
import hashlib
import json
import math
import os
from pathlib import Path
import sys
import tempfile
from urllib.parse import unquote, urlparse

from PIL import Image, ImageDraw, ImageOps

VERSION = 1


def local_path(value):
    url = urlparse(value)
    if url.scheme == "file" and url.netloc in ("", "localhost"):
        return Path(unquote(url.path))
    if not url.scheme and value.startswith("/"):
        return Path(value)
    raise ValueError("Se requiere una imagen local")


def render(source, width, height, radius):
    """The source is uniformly cropped. Only the alpha mask is supersampled."""
    with Image.open(source) as original:
        image = ImageOps.fit(ImageOps.exif_transpose(original).convert("RGB"),
                             (width, height), method=Image.Resampling.LANCZOS)
    # Keep the supersampled mask bounded on very large displays.
    scale = max(1, min(4, int(math.sqrt(64_000_000 / (width * height)))))
    w, h = width * scale, height * scale
    r = min(max(0, radius * scale), w * 0.20 / 0.52, h * 0.50)

    def quadratic(a, b, c):
        return [((1-t)**2*a[0] + 2*(1-t)*t*b[0] + t*t*c[0],
                 (1-t)**2*a[1] + 2*(1-t)*t*b[1] + t*t*c[1])
                for t in (i / 32 for i in range(33))]

    # The left edge runs from 66% of the full card at the top to 48% at the bottom.
    points = [(w * (0.66 - 0.48) / 0.52, 0), (w-r, 0)]
    points += quadratic((w-r, 0), (w, 0), (w, r))
    points += [(w, h-r)]
    points += quadratic((w, h-r), (w, h), (w-r, h))
    points += [(0, h)]
    mask = Image.new("L", (w, h))
    ImageDraw.Draw(mask).polygon(points, fill=255)
    image.putalpha(mask.resize((width, height), Image.Resampling.LANCZOS))
    return image


def cached(source, width, height, radius, cache):
    if not (1 <= width <= 4096 and 1 <= height <= 4096 and math.isfinite(radius)):
        raise ValueError("Dimensiones de arte inválidas")
    stat = source.stat()
    key = hashlib.sha256(json.dumps([VERSION, str(source), stat.st_size, stat.st_mtime_ns,
                                     width, height, radius]).encode()).hexdigest()
    cache.mkdir(parents=True, exist_ok=True)
    output = cache / (key + ".png")
    if not output.exists():
        with tempfile.NamedTemporaryFile(dir=cache, suffix=".tmp", delete=False) as tmp:
            temporary = Path(tmp.name)
        try:
            render(source, width, height, radius).save(temporary, format="PNG", compress_level=3)
            temporary.replace(output)
        finally:
            temporary.unlink(missing_ok=True)
    # Bound the number of size variants retained after window resizing.
    entries = sorted(cache.glob("*.png"), key=lambda p: p.stat().st_mtime_ns, reverse=True)
    for old in entries[24:]:
        if old != output:
            old.unlink(missing_ok=True)
    return output


def main():
    source = local_path(sys.argv[1])
    width, height = int(sys.argv[2]), int(sys.argv[3])
    radius = float(sys.argv[4])
    cache = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache") / "astershell" / "rendered-art"
    print(json.dumps({"url": cached(source, width, height, radius, cache).as_uri()}))


if __name__ == "__main__":
    main()
