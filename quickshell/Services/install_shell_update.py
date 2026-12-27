"""Install a selected Git revision and restore the previous revision."""
import argparse
from contextlib import contextmanager
import fcntl
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

ROOT = Path(os.environ.get("VSHELL_SOURCE_ROOT") or Path(__file__).resolve().parents[2])
REPOSITORY = "JessVolet/AsterShell"
SHA = re.compile(r"[0-9a-f]{40}")
TAG = re.compile(r"v?[0-9]+\.[0-9]+\.[0-9]+")


def rebuild_checkout(root, binary, tags):
    """Build in the checkout and atomically replace its executable on success."""
    root, binary = Path(root).resolve(), Path(binary).resolve()
    if binary != root / "core/bin/vshell" or not binary.is_file():
        raise ValueError("El ejecutable no pertenece a esta copia del proyecto.")
    if tags not in ("withshell", "withshell,withqtruntime"):
        raise ValueError("La compilación actual no tiene un perfil actualizable.")
    def run(command, cwd):
        timeout = 1800 if command[-1] == "qtruntime" else 600
        result = subprocess.run(command, cwd=cwd, capture_output=True, text=True, timeout=timeout,
                                env=dict(os.environ, GOTOOLCHAIN="go1.27.3"))
        if result.returncode:
            raise ValueError("No se pudo recompilar V-Shell. " +
                             (result.stderr.strip() or result.stdout.strip())[-1200:])

    run(["make", "-C", "core", "sync-shell"], root)
    with tempfile.TemporaryDirectory(prefix=".vshell-build-", dir=binary.parent) as directory:
        temporary = Path(directory)
        library = root / "core/internal/qtruntimeembed/lib"
        backup = temporary / "runtime-backup"
        rebuild_runtime = False
        if "withqtruntime" in tags:
            script = (root / "dev/build-dux-runtime.sh").read_text()
            match = re.search(r"^revision=([0-9a-f]{40})$", script, re.MULTILINE)
            if not match:
                raise ValueError("No se pudo identificar la revisión del runtime Qt.")
            marker = library / ".source-revision"
            installed = marker.read_text().strip() if marker.exists() else ""
            rebuild_runtime = (installed != match.group(1) or
                               not (library / "libdux-qt-runtime.so.0").is_file())
        if rebuild_runtime and library.exists():
            shutil.copytree(library, backup)
        try:
            if rebuild_runtime:
                run(["make", "-C", "core", "qtruntime"], root)
                if (not (library / "libdux-qt-runtime.so.0").is_file() or
                        not (library / ".source-revision").is_file() or
                        (library / ".source-revision").read_text().strip() != match.group(1)):
                    raise ValueError("El runtime Qt compilado no coincide con la revisión solicitada.")
            output = temporary / "vshell"
            run(["go", "build", "-tags", tags, "-o", str(output), "./cmd/vshell"], root / "core")
            os.replace(output, binary)
        except (OSError, ValueError, subprocess.SubprocessError):
            if rebuild_runtime:
                if library.exists():
                    shutil.rmtree(library)
                if backup.exists():
                    shutil.copytree(backup, library)
            raise


class Installer:
    def __init__(self, root=ROOT, source=None, builder=None):
        self.root = Path(root).resolve()
        self.source = source or f"https://github.com/{REPOSITORY}.git"
        self.builder = builder

    def git(self, *args):
        result = subprocess.run(
            ["git", "-c", "core.hooksPath=/dev/null", "-C", str(self.root), *args],
            capture_output=True, text=True, timeout=120)
        if result.returncode:
            raise ValueError(result.stderr.strip() or "Git no pudo completar la operación.")
        return result.stdout.strip()

    def inspect(self):
        if Path(self.git("rev-parse", "--show-toplevel")).resolve() != self.root:
            raise ValueError("V-Shell debe estar en una copia Git independiente.")
        if self.git("symbolic-ref", "--short", "HEAD") != "main":
            raise ValueError("La actualización requiere la rama main.")
        if self.git("status", "--porcelain", "--untracked-files=normal"):
            raise ValueError("Hay cambios locales. Guárdalos en Git antes de actualizar.")
        head = self.git("rev-parse", "HEAD")
        if not SHA.fullmatch(head):
            raise ValueError("No se pudo identificar el commit local.")
        return head

    def state_path(self):
        path = Path(self.git("rev-parse", "--git-path", "vshell-update.json"))
        return path if path.is_absolute() else self.root / path

    def state(self):
        try:
            data = json.loads(self.state_path().read_text())
            if all(SHA.fullmatch(data.get(key, "")) for key in ("previous", "installed")):
                return data
        except (OSError, ValueError, TypeError):
            pass
        return {}

    @contextmanager
    def exclusive(self):
        with self.state_path().with_name("vshell-update.lock").open("a") as lock:
            try:
                fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
            except BlockingIOError as error:
                raise ValueError("Ya hay otra actualización en curso.") from error
            yield

    def save_state(self, data):
        path = self.state_path()
        with tempfile.NamedTemporaryFile(mode="w", dir=path.parent, delete=False) as file:
            temp = Path(file.name)
            json.dump(data, file)
        try:
            os.replace(temp, path)
        finally:
            temp.unlink(missing_ok=True)

    def status(self):
        state = self.state()
        try:
            checkout = Path(self.git("rev-parse", "--show-toplevel")).resolve() == self.root
        except (OSError, ValueError, subprocess.SubprocessError):
            checkout = False
        try:
            rollback = bool(checkout and state and self.inspect() == state["installed"])
        except ValueError:
            rollback = False
        return {"sourceCheckout": checkout, "rollback": rollback}

    def install(self, mode, target):
        with self.exclusive():
            old = self.inspect()
            if mode == "commits" and SHA.fullmatch(target):
                ref = "refs/heads/main"
            elif mode == "releases" and TAG.fullmatch(target):
                ref = "refs/tags/" + target
            else:
                raise ValueError("Destino de actualización inválido.")
            self.git("fetch", "--no-tags", self.source, ref)
            new = self.git("rev-parse", "FETCH_HEAD^{commit}")
            if mode == "commits" and new != target:
                raise ValueError("main cambió desde la consulta. Busca actualizaciones otra vez.")
            if old == new:
                return {"message": "La copia local ya está al día."}
            if self.git("merge-base", old, new) != old:
                raise ValueError("La actualización no es un avance directo del historial local.")
            if self.inspect() != old:
                raise ValueError("El commit local cambió durante la descarga.")
            self.git("update-ref", "refs/vshell/previous", old)
            self.git("merge", "--ff-only", "--no-overwrite-ignore", new)
            if self.builder:
                try:
                    self.builder()
                except (OSError, ValueError, subprocess.SubprocessError):
                    if self.inspect() == new:
                        self.git("reset", "--keep", old)
                    raise
            self.save_state({"previous": old, "installed": new})
            return {"message": "Actualización aplicada.", "reload": True,
                    "restart": self.builder is not None}

    def rollback(self):
        with self.exclusive():
            head = self.inspect()
            state = self.state()
            if not state or head != state["installed"]:
                raise ValueError("No hay una actualización reversible en el commit actual.")
            previous = state["previous"]
            if self.git("rev-parse", "refs/vshell/previous") != previous:
                raise ValueError("La referencia de recuperación no coincide.")
            self.git("reset", "--keep", previous)
            if self.builder:
                try:
                    self.builder()
                except (OSError, ValueError, subprocess.SubprocessError):
                    if self.inspect() == previous:
                        self.git("reset", "--keep", head)
                    raise
            self.state_path().unlink(missing_ok=True)
            return {"message": "Versión anterior restaurada.", "reload": True,
                    "restart": self.builder is not None}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("action", choices=("status", "install", "rollback"))
    parser.add_argument("mode", nargs="?", default="")
    parser.add_argument("target", nargs="?", default="")
    args = parser.parse_args()
    binary = os.environ.get("VSHELL_UPDATE_BINARY")
    tags = os.environ.get("VSHELL_BUILD_TAGS", "")
    builder = (lambda: rebuild_checkout(ROOT, binary, tags)) if binary else None
    installer = Installer(builder=builder)
    try:
        result = (installer.status() if args.action == "status" else
                  installer.rollback() if args.action == "rollback" else
                  installer.install(args.mode, args.target))
    except (OSError, ValueError, subprocess.SubprocessError) as error:
        result = {"error": str(error)}
    print(json.dumps(result))


if __name__ == "__main__":
    main()
