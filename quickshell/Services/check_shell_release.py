"""Read GitHub release and commit metadata. Never installs or changes the checkout."""
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen

ROOT = Path(os.environ.get("VSHELL_SOURCE_ROOT") or Path(__file__).resolve().parents[2])


def github_json(endpoint):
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


def repository_path(repository):
    if not re.fullmatch(r"[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+", repository):
        raise ValueError("Repositorio inválido")
    return f"repos/{repository}"


def latest_release(repository):
    return github_json(repository_path(repository) + "/releases/latest")


def local_revision(root=ROOT):
    def git(*args):
        return subprocess.run(["git", "-C", str(root), *args], capture_output=True,
                              text=True, timeout=5, check=True).stdout.strip()
    try:
        if Path(git("rev-parse", "--show-toplevel")).resolve() != root.resolve():
            raise ValueError("La carpeta de la shell no es un repositorio Git.")
        sha = git("rev-parse", "HEAD")
        if not re.fullmatch(r"[0-9a-f]{40}", sha):
            raise ValueError("No se pudo identificar el commit local.")
        return sha
    except (OSError, subprocess.SubprocessError) as error:
        raise ValueError("No se pudo leer el commit local de Git.") from error


def compare_commits(repository, local):
    base = repository_path(repository)
    if not re.fullmatch(r"[0-9a-f]{40}", local):
        raise ValueError("Commit local inválido.")
    remote = github_json(base + "/commits/main")["sha"]
    if not re.fullmatch(r"[0-9a-f]{40}", remote):
        raise ValueError("GitHub devolvió un commit inválido.")
    if local == remote:
        return {"status": "identical", "remote": remote, "count": 0}
    comparison = github_json(base + f"/compare/{local}...{remote}")
    return {"status": comparison["status"], "remote": remote,
            "count": comparison.get("ahead_by", 0)}


def main():
    try:
        repository = sys.argv[1]
        if len(sys.argv) > 2 and sys.argv[2] == "--commits":
            result = compare_commits(repository, local_revision())
        else:
            release = latest_release(repository)
            result = {"tag": release.get("tag_name", "")}
        print(json.dumps(result))
    except HTTPError as error:
        print(json.dumps({"error": "No hay una versión publicada o el repositorio o commit no es accesible."
                          if error.code == 404 else f"GitHub respondió con el código {error.code}."}))
    except ValueError as error:
        print(json.dumps({"error": str(error)}))
    except (OSError, URLError, KeyError, IndexError, subprocess.SubprocessError):
        print(json.dumps({"error": "No se pudo consultar GitHub. Revisa la conexión y el repositorio."}))


if __name__ == "__main__":
    main()
