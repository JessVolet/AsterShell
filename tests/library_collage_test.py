import json
import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "quickshell/Services"))
import generate_library_collage as collage


class CollageTest(unittest.TestCase):
    def test_local_cache_and_rotation(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            cover = root / "cover art.png"
            Image.new("RGB", (120, 240), "red").save(cover)
            sources = collage.local_sources([cover.as_uri(), cover.as_uri(), "https://example.com/a.png"])
            self.assertEqual(len(sources), 1)
            self.assertNotEqual(collage.cache_key(sources, 1), collage.cache_key(sources, 2))
            with patch.dict(os.environ, {"XDG_CACHE_HOME": directory}), patch("builtins.print") as output:
                collage.main([cover.as_uri()])
                url = json.loads(output.call_args.args[0])["url"]
                self.assertTrue(url.startswith(root.as_uri()))
                cached = list((root / "astershell" / "collages").glob("*.png"))
                self.assertEqual(len(cached), 1)
                with Image.open(cached[0]) as image:
                    self.assertEqual(image.size, (collage.SIZE, collage.SIZE))
                with patch.object(collage, "build", side_effect=AssertionError("cache miss")):
                    collage.main([cover.as_uri()])
                    self.assertEqual(json.loads(output.call_args.args[0])["url"], url)

    def test_invalid_art_is_skipped(self):
        with tempfile.TemporaryDirectory() as directory:
            invalid = Path(directory) / "bad.png"
            invalid.write_text("not an image")
            self.assertIsNone(collage.build(collage.local_sources([str(invalid)]), "seed"))


if __name__ == "__main__":
    unittest.main()
