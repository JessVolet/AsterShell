"""Check the latest stable GitHub release. Never installs or executes downloads."""
import json
import re
import shutil
import subprocess
import sys
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen


def latest_release(repository):
    if not re.fullmatch(r"[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+", repository):
        raise ValueError("Repositorio inválido")
    endpoint = f"repos/{repository}/releases/latest"
    # gh can also read private repositories through the user's existing login.
    if shutil.which("gh"):
        try:
            result = subprocess.run(["gh", "api", endpoint], capture_output=True, text=True,
                                    timeout=12, check=False)
            if result.returncode == 0:
                return json.loads(result.stdout)
        except (OSError, subprocess.TimeoutExpired, json.JSONDecodeError):
            pass
    request = Request("https://api.github.com/" + endpoint, headers={
        "Accept": "application/vnd.github+json", "User-Agent": "V-Shell-update-checker"
    })
    with urlopen(request, timeout=12) as response:
        return json.load(response)


def main():
    try:
        release = latest_release(sys.argv[1])
        tag = release.get("tag_name", "")
        print(json.dumps({"tag": tag, "url": release.get("html_url", "")}))
    except HTTPError as error:
        print(json.dumps({"error": "No hay una versión publicada o el repositorio no es accesible."
                          if error.code == 404 else f"GitHub respondió con el código {error.code}."}))
    except (OSError, URLError, ValueError, KeyError, IndexError) as error:
        print(json.dumps({"error": "No se pudo consultar GitHub. Revisa la conexión y el repositorio."}))


if __name__ == "__main__":
    main()
