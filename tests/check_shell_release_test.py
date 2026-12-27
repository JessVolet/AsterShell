import sys
from pathlib import Path
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "quickshell/Services"))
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

    def test_compare_commits(self):
        local, remote = "a"*40, "b"*40
        with patch.object(checker, "github_json", side_effect=[
                {"sha": remote}, {"status": "ahead", "ahead_by": 3}]) as api:
            result = checker.compare_commits("owner/repo", local)
            self.assertEqual(result, {"status": "ahead", "remote": remote, "count": 3})
            self.assertEqual(api.call_args.args[0], f"repos/owner/repo/compare/{local}...{remote}")
        with patch.object(checker, "github_json", return_value={"sha": local}) as api:
            self.assertEqual(checker.compare_commits("owner/repo", local)["status"], "identical")
            self.assertEqual(api.call_count, 1)
        with self.assertRaises(ValueError):
            checker.compare_commits("owner/repo", "--bad")
