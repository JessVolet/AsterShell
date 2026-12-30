import importlib.util
from pathlib import Path
import unittest

spec = importlib.util.spec_from_file_location(
    "workspace_return", Path(__file__).resolve().parents[1] / "dev/aster-workspace-return.py"
)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)


class WorkspaceReturnTest(unittest.TestCase):
    def setUp(self):
        self.spaces = [
            {"id": 1, "name": "inicio"},
            {"id": 2, "name": "apps", "is_focused": True},
            {"id": 3, "name": "juegos"},
        ]

    def test_last_app_returns(self):
        self.assertEqual(module.return_target(2, self.spaces, []), "inicio")

    def test_other_windows_remain(self):
        self.assertIsNone(module.return_target(2, self.spaces, [{"workspace_id": 2}]))

    def test_does_not_interrupt_other_workspace(self):
        self.assertIsNone(module.return_target(3, self.spaces, []))
        self.spaces[1]["is_focused"] = False
        self.spaces[2]["is_focused"] = True
        self.assertIsNone(module.return_target(3, self.spaces, []))

    def test_steam_and_missing_home(self):
        self.spaces[1]["name"] = "steam-bp"
        self.assertEqual(module.return_target(2, self.spaces, []), "inicio")
        self.assertIsNone(module.return_target(2, self.spaces[1:], []))


if __name__ == "__main__":
    unittest.main()
