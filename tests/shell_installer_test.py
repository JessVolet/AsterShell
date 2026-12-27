import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch
from types import SimpleNamespace
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "quickshell/Services"))
from install_shell_update import Installer, rebuild_checkout


class InstallerTest(unittest.TestCase):
    def git(self, directory, *args):
        return subprocess.run(["git", "-C", str(directory), *args], check=True,
                              capture_output=True, text=True).stdout.strip()

    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        base = Path(self.temp.name)
        self.source = base / "source"
        self.source.mkdir()
        self.git(self.source, "init", "-b", "main")
        self.git(self.source, "config", "user.name", "Test")
        self.git(self.source, "config", "user.email", "test@example.com")
        self.commit("first")
        self.local = base / "local"
        self.git(base, "clone", str(self.source), str(self.local))
        self.old = self.git(self.local, "rev-parse", "HEAD")
        self.new = self.commit("second")
        self.git(self.source, "tag", "v0.2.0")
        self.installer = Installer(self.local, str(self.source))

    def commit(self, value):
        (self.source / "file").write_text(value)
        self.git(self.source, "add", "file")
        self.git(self.source, "commit", "-m", value)
        return self.git(self.source, "rev-parse", "HEAD")

    def test_install_and_rollback(self):
        self.assertTrue(self.installer.status()["sourceCheckout"])
        self.assertTrue(self.installer.install("commits", self.new)["reload"])
        self.assertEqual(self.git(self.local, "rev-parse", "HEAD"), self.new)
        self.assertTrue(self.installer.status()["rollback"])
        self.assertTrue(self.installer.rollback()["reload"])
        self.assertEqual(self.git(self.local, "rev-parse", "HEAD"), self.old)
        self.assertFalse(self.installer.status()["rollback"])

    def test_embedded_tree_is_not_an_update_checkout(self):
        extracted = Path(self.temp.name) / "extracted"
        extracted.mkdir()
        self.assertEqual(Installer(extracted).status(),
                         {"sourceCheckout": False, "rollback": False})

    def test_release_and_dirty_tree(self):
        (self.local / "file").write_text("local changes")
        with self.assertRaisesRegex(ValueError, "cambios locales"):
            self.installer.install("releases", "v0.2.0")
        self.git(self.local, "restore", "file")
        self.assertTrue(self.installer.install("releases", "v0.2.0")["reload"])
        (self.local / "extra").write_text("keep")
        with self.assertRaises(ValueError):
            self.installer.rollback()

    def test_stale_target_and_invalid_tag(self):
        with self.assertRaisesRegex(ValueError, "main cambió"):
            self.installer.install("commits", self.old)
        with self.assertRaises(ValueError):
            self.installer.install("releases", "--bad")
        self.assertEqual(self.git(self.local, "rev-parse", "HEAD"), self.old)

    def test_build_and_rollback_are_requested_for_checkout_binary(self):
        revisions = []
        self.installer.builder = lambda: revisions.append(self.git(self.local, "rev-parse", "HEAD"))
        self.assertTrue(self.installer.install("commits", self.new)["restart"])
        self.assertTrue(self.installer.rollback()["restart"])
        self.assertEqual(revisions, [self.new, self.old])

    def test_failed_build_restores_checkout_and_preserves_rollback_state(self):
        def fail():
            raise ValueError("build failed")

        self.installer.builder = fail
        with self.assertRaisesRegex(ValueError, "build failed"):
            self.installer.install("commits", self.new)
        self.assertEqual(self.git(self.local, "rev-parse", "HEAD"), self.old)
        self.assertFalse(self.installer.status()["rollback"])
        self.installer.builder = lambda: None
        self.installer.install("commits", self.new)
        self.installer.builder = fail
        with self.assertRaisesRegex(ValueError, "build failed"):
            self.installer.rollback()
        self.assertEqual(self.git(self.local, "rev-parse", "HEAD"), self.new)
        self.assertTrue(self.installer.status()["rollback"])

    def test_rebuild_rejects_unrelated_binary(self):
        with self.assertRaisesRegex(ValueError, "no pertenece"):
            rebuild_checkout(self.local, self.source / "vshell", "withshell")

    def test_native_runtime_upgrade_is_verified_and_restored_on_failure(self):
        binary = self.local / "core/bin/vshell"
        binary.parent.mkdir(parents=True)
        binary.write_bytes(b"old executable")
        library = self.local / "core/internal/qtruntimeembed/lib"
        library.mkdir(parents=True)
        (library / "libdux-qt-runtime.so.0").write_bytes(b"old runtime")
        (library / ".source-revision").write_text("1" * 40)
        script = self.local / "dev/build-dux-runtime.sh"
        script.parent.mkdir()
        script.write_text("revision=" + "2" * 40 + "\n")
        calls = []

        def run(command, **kwargs):
            calls.append(command)
            if command[-1] == "qtruntime":
                (library / "libdux-qt-runtime.so.0").write_bytes(b"new runtime")
                (library / ".source-revision").write_text("2" * 40)
            if command[0] == "go":
                return SimpleNamespace(returncode=1, stderr="build failed", stdout="")
            return SimpleNamespace(returncode=0, stderr="", stdout="")

        with patch("install_shell_update.subprocess.run", side_effect=run):
            with self.assertRaisesRegex(ValueError, "recompilar"):
                rebuild_checkout(self.local, binary, "withshell,withqtruntime")
        self.assertTrue(any(call[-1] == "qtruntime" for call in calls))
        self.assertEqual((library / "libdux-qt-runtime.so.0").read_bytes(), b"old runtime")
        self.assertEqual((library / ".source-revision").read_text(), "1" * 40)
        self.assertEqual(binary.read_bytes(), b"old executable")

    def test_native_runtime_rejects_unverified_build(self):
        binary = self.local / "core/bin/vshell"
        binary.parent.mkdir(parents=True)
        binary.write_bytes(b"old executable")
        script = self.local / "dev/build-dux-runtime.sh"
        script.parent.mkdir()
        script.write_text("revision=" + "2" * 40 + "\n")
        result = SimpleNamespace(returncode=0, stderr="", stdout="")
        with patch("install_shell_update.subprocess.run", return_value=result):
            with self.assertRaisesRegex(ValueError, "no coincide"):
                rebuild_checkout(self.local, binary, "withshell,withqtruntime")
        self.assertEqual(binary.read_bytes(), b"old executable")

    def test_rebuild_replaces_binary_only_after_success(self):
        core = self.local / "core"
        command = core / "cmd/vshell"
        command.mkdir(parents=True)
        binary = core / "bin/vshell"
        binary.parent.mkdir()
        binary.write_bytes(b"previous binary")
        (core / "go.mod").write_text("module example.invalid/vshell-test\n\ngo 1.27\n")
        (core / "Makefile").write_text("sync-shell:\n\t@true\n")
        main = command / "main.go"
        main.write_text('package main\nimport "fmt"\nfunc main() { fmt.Print("updated") }\n')
        rebuild_checkout(self.local, binary, "withshell")
        self.assertEqual(subprocess.check_output([str(binary)], text=True), "updated")
        previous = binary.read_bytes()
        main.write_text("invalid Go source")
        with self.assertRaisesRegex(ValueError, "recompilar"):
            rebuild_checkout(self.local, binary, "withshell")
        self.assertEqual(binary.read_bytes(), previous)


if __name__ == "__main__":
    unittest.main()
