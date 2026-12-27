"""Check evdev navigation translation without opening input devices."""
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "quickshell/Services"))
from gamepad_navigation import navigation_event


class NavigationEventTest(unittest.TestCase):
    def test_buttons_only_emit_on_press(self):
        hats = {}
        self.assertEqual(navigation_event(1, 0x130, 1, hats, 1), "BTN_SOUTH")
        for value in (0, 2):
            self.assertIsNone(navigation_event(1, 0x130, value, hats, 1))
        self.assertIsNone(navigation_event(1, 0x110, 1, hats, 1))

    def test_hat_changes_are_independent_per_device(self):
        hats = {}
        self.assertEqual(navigation_event(3, 0x10, 1, hats, 1), "BTN_DPAD_RIGHT")
        self.assertIsNone(navigation_event(3, 0x10, 1, hats, 1))
        self.assertEqual(navigation_event(3, 0x10, 1, hats, 2), "BTN_DPAD_RIGHT")
        self.assertEqual(navigation_event(3, 0x10, -1, hats, 1), "BTN_DPAD_LEFT")
        self.assertIsNone(navigation_event(3, 0x10, 0, hats, 1))
        self.assertEqual(navigation_event(3, 0x10, -1, hats, 1), "BTN_DPAD_LEFT")
        self.assertEqual(navigation_event(3, 0x11, -1, hats, 1), "BTN_DPAD_UP")
        self.assertEqual(navigation_event(3, 0x11, 1, hats, 1), "BTN_DPAD_DOWN")
        self.assertIsNone(navigation_event(3, 0x00, 1, hats, 1))


if __name__ == "__main__":
    unittest.main()
