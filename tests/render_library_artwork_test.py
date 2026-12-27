import sys
from pathlib import Path
import tempfile
import unittest

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "quickshell/Services"))
import render_library_artwork as artwork


class ArtworkTest(unittest.TestCase):
    def test_mask_and_uniform_crop(self):
        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / "source.png"
            image = Image.new("RGB", (400, 400), "red")
            image.paste("blue", (200, 0, 400, 400))
            image.save(source)
            result = artwork.render(source, 104, 180, 12)
            self.assertEqual(result.size, (104, 180))
            self.assertEqual(result.getpixel((0, 0))[3], 0)
            self.assertEqual(result.getpixel((50, 90))[3], 255)
            self.assertGreater(sum(result.getchannel("A").histogram()[1:255]), 0)
            # The source is cropped centrally, leaving the color boundary centered.
            self.assertGreater(result.getpixel((49, 110))[0], 200)
            self.assertGreater(result.getpixel((54, 110))[2], 200)

    def test_cache_and_local_sources(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / "a b.png"
            Image.new("RGB", (20, 20), "green").save(source)
            self.assertEqual(artwork.local_path(source.as_uri()), source)
            with self.assertRaises(ValueError):
                artwork.local_path("https://example.com/a.png")
            first = artwork.cached(source, 52, 80, 5, root / "cache")
            self.assertEqual(first, artwork.cached(source, 52, 80, 5, root / "cache"))
            self.assertNotEqual(first, artwork.cached(source, 53, 80, 5, root / "cache"))


if __name__ == "__main__":
    unittest.main()
