import sys
from pathlib import Path
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "system"))
import check_shell_release as checker


class ReleaseCheckTest(unittest.TestCase):
    def test_rejects_invalid_repository(self):
        with self.assertRaises(ValueError):
            checker.latest_release("owner/repo?other")

    def test_uses_existing_gh_authentication(self):
        with patch.object(checker.shutil, "which", return_value="/usr/bin/gh"), \
             patch.object(checker.subprocess, "run") as run:
            run.return_value.returncode = 0
            run.return_value.stdout = '{"tag_name":"v0.2.0"}'
            self.assertEqual(checker.latest_release("owner/repo")["tag_name"], "v0.2.0")
            self.assertEqual(run.call_args.args[0], ["gh", "api", "repos/owner/repo/releases/latest"])
