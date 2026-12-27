"""Build a cached library collage from local artwork. Never downloads files."""
import hashlib
import json
import math
import os
from pathlib import Path
import random
import re
import sys
import tempfile
import time
from urllib.parse import unquote, urlparse

from PIL import Image, ImageOps, UnidentifiedImageError

VERSION = "1"
PERIOD = 6 * 60 * 60
SIZE = 1280
TILE = (192, 272)


def local_sources(values):
    result = []
    seen = set()
    for value in values:
        url = urlparse(value)
        if url.scheme == "file" and url.netloc in ("", "localhost"):
            path = Path(unquote(url.path))
        elif not url.scheme and value.startswith("/"):
            path = Path(value)
        else:
            continue
        try:
            stat = path.stat()
            if not path.is_file() or str(path) in seen:
                continue
        except OSError:
            continue
        seen.add(str(path))
        result.append((path, stat.st_size, stat.st_mtime_ns))
    return sorted(result, key=lambda item: str(item[0]))


def cache_key(sources, bucket):
    data = [VERSION, bucket, [(str(p), size, mtime) for p, size, mtime in sources]]
    return hashlib.sha256(json.dumps(data, ensure_ascii=False).encode()).hexdigest()


def build(sources, seed):
    rng = random.Random(seed)
    candidates = list(sources)
    rng.shuffle(candidates)
    tiles = []
    for path, _, _ in candidates:
        try:
            with Image.open(path) as original:
                image = ImageOps.exif_transpose(original).convert("RGB")
                tiles.append(ImageOps.fit(image, TILE, method=Image.Resampling.LANCZOS))
        except (OSError, ValueError, UnidentifiedImageError, Image.DecompressionBombError):
            continue
        if len(tiles) >= 36:
            break
    if not tiles:
        return None
    # Overscan before rotating so the final square has no empty corners.
    extent = math.ceil(SIZE * math.sqrt(2)) + 2 * max(TILE)
    sheet = Image.new("RGB", (extent, extent))
    order = list(range(len(tiles)))
    for y in range(0, extent, TILE[1]):
        for x in range(0, extent, TILE[0]):
            if not order:
                order = list(range(len(tiles)))
            rng.shuffle(order)
            sheet.paste(tiles[order.pop()], (x, y))
    sheet = sheet.rotate(13, resample=Image.Resampling.BICUBIC)
    left = (extent - SIZE) // 2
    return sheet.crop((left, left, left + SIZE, left + SIZE))


def main(values):
    sources = local_sources(values)
    if not sources:
        print(json.dumps({"url": ""}))
        return
    bucket = int(time.time()) // PERIOD
    key = cache_key(sources, bucket)
    cache = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache") / "astershell" / "collages"
    cache.mkdir(parents=True, exist_ok=True)
    output = cache / (key + ".png")
    if not output.exists():
        image = build(sources, key)
        if image is None:
            print(json.dumps({"url": ""}))
            return
        with tempfile.NamedTemporaryFile(dir=cache, suffix=".tmp", delete=False) as tmp:
            temp = Path(tmp.name)
        try:
            image.save(temp, format="PNG", compress_level=3)
            temp.replace(output)
        finally:
            temp.unlink(missing_ok=True)
    # Retain a few previous versions for active shell instances.
    old = sorted((p for p in cache.glob("*.png") if re.fullmatch(r"[0-9a-f]{64}\.png", p.name)),
                 key=lambda p: p.stat().st_mtime, reverse=True)
    for path in old[4:]:
        if path != output:
            path.unlink(missing_ok=True)
    print(json.dumps({"url": output.as_uri()}))


if __name__ == "__main__":
    main(sys.argv[1:])
