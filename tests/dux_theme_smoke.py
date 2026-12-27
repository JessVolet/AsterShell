#!/usr/bin/env python3
"""Verify DCommon color pairs in every Aster appearance."""
import os
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
env = dict(os.environ, ASTER_DUX_CHECK="1", QT_QPA_PLATFORM="offscreen",
           QT_QUICK_BACKEND="software")
try:
    result = subprocess.run([str(ROOT / "dev/run-dux-gallery.sh")], env=env,
                            capture_output=True, text=True, timeout=10)
except subprocess.TimeoutExpired:
    raise SystemExit("DCommon theme check timed out")
output = result.stdout + result.stderr
if result.returncode or "DUX_THEME_OK" not in output or any(
        error in output for error in ("DUX_THEME_FAIL", "TypeError:", "ReferenceError:",
                                      "Unable to assign", "Failed to load configuration")):
    raise SystemExit(output)
print("DCommon theme roles OK")
