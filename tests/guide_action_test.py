import importlib.util
from pathlib import Path
import unittest

spec = importlib.util.spec_from_file_location(
    "guide_action", Path(__file__).resolve().parents[1] / "dev/aster-guide-action.py"
)
guide = importlib.util.module_from_spec(spec)
spec.loader.exec_module(guide)


class GuideActionTest(unittest.TestCase):
    def test_external_windows_return(self):
        for window in (None, {}, {"app_id": "gamescope"}, {"app_id": "org.mozilla.firefox"}):
            self.assertTrue(guide.should_return(window))

    def test_shell_keeps_overlay_behavior(self):
        self.assertFalse(guide.should_return({"app_id": "dev.aster.shell"}))


if __name__ == "__main__":
    unittest.main()
