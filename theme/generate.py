#!/usr/bin/env python3
"""Generate the shell's Material color roles without modifying system themes."""
import argparse
import json
from pathlib import Path
import subprocess

HERE = Path(__file__).resolve().parent

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    source = parser.add_mutually_exclusive_group()
    source.add_argument("--color", default=None, help="Source color, e.g. '#1745ff'")
    source.add_argument("--image", type=Path, help="Source wallpaper")
    parser.add_argument("--mode", choices=("light", "dark"), default="light")
    parser.add_argument("--output", type=Path, default=HERE / "active.json",
                        help="Destination for the generated palette")
    args = parser.parse_args()
    command = ["matugen", "--config", str(HERE / "matugen.toml"), "--dry-run",
               "--json", "hex", "--mode", args.mode, "--type", "scheme-vibrant"]
    if args.image:
        command += ["--source-color-index", "0", "image", str(args.image.resolve())]
    else:
        command += ["color", "hex", args.color or "#1745ff"]
    result = subprocess.run(command, check=True, capture_output=True, text=True)
    data = json.loads(result.stdout)
    roles = {name: value["default"]["color"] for name, value in data["colors"].items()}
    args.output.parent.mkdir(parents=True, exist_ok=True)
    # Replace atomically so readers never see a partial palette.
    temporary = args.output.with_suffix(args.output.suffix + ".tmp")
    temporary.write_text(json.dumps({"mode": args.mode, "colors": roles}, indent=2) + "\n")
    temporary.replace(args.output)

if __name__ == "__main__":
    main()
