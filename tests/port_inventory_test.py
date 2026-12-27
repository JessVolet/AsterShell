"""Keep the migration map in sync with owned QML, JavaScript and Python sources."""
from pathlib import Path
import re
import subprocess
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]


class PortInventoryTest(unittest.TestCase):
    def test_owned_sources_have_a_migration_record(self):
        records = set(re.findall(r"^\| `([^`]+\.(?:qml|js|py))` \|", (ROOT / "docs/dux-port-map.md").read_text(), re.M))
        sources = {
            str(path.relative_to(ROOT / "quickshell"))
            for path in (ROOT / "quickshell").rglob("*")
            if path.suffix in {".qml", ".js", ".py"}
            and "DCommon" not in path.parts
            and "__pycache__" not in path.parts
        }
        self.assertEqual(sorted(sources - records), [], "Documentar la decisión de porteo de cada archivo")
        self.assertEqual(sorted(records - sources), [], "Retirar fichas de archivos que ya no existen")

    def test_generated_evidence_is_current(self):
        subprocess.run([sys.executable, str(ROOT / "dev/port-evidence.py"), "--check"],
                       cwd=ROOT, check=True)


if __name__ == "__main__":
    unittest.main()
