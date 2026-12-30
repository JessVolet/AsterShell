package qtruntimeembed

import (
	"bytes"
	"debug/elf"
	"fmt"
	"io/fs"
	"os"
	"path"
	"path/filepath"
	"runtime"

	"github.com/duxlabs-dev/dux-go/qtruntime"
	"github.com/duxlabs-dev/dux-go/shellapp/shellfs"
)

const (
	libRoot  = "lib"
	cacheDir = "vshell"
)

func Available() bool {
	info, err := fs.Stat(libFS, path.Join(libRoot, qtruntime.Soname))
	return err == nil && !info.IsDir()
}

func Extract() (string, error) {
	if !Available() {
		return "", nil
	}
	// An ignored build artifact may have been copied from another console.
	// Reject it before dlopen rather than falling back to an incompatible Qt.
	data, err := fs.ReadFile(libFS, path.Join(libRoot, qtruntime.Soname))
	if err != nil {
		return "", err
	}
	if err = validateMachine(data, runtime.GOARCH); err != nil {
		return "", err
	}
	sub, err := fs.Sub(libFS, libRoot)
	if err != nil {
		return "", err
	}
	userCache, err := os.UserCacheDir()
	if err != nil {
		return "", err
	}
	// the cache dir rather than the runtime tmpfs keeps the mapped code evictable
	baseDir := filepath.Join(userCache, cacheDir, "qtruntime")
	dir, err := shellfs.Extract(sub, baseDir)
	if err != nil {
		return "", err
	}
	// dlopen maps the whole file, so a running older shell keeps its copy after the unlink
	shellfs.Prune(baseDir, dir)
	return filepath.Join(dir, qtruntime.Soname), nil
}

func validateMachine(data []byte, arch string) error {
	f, err := elf.NewFile(bytes.NewReader(data))
	if err != nil {
		return fmt.Errorf("runtime Qt inválido: %w", err)
	}
	want := map[string]elf.Machine{"amd64": elf.EM_X86_64, "arm64": elf.EM_AARCH64, "arm": elf.EM_ARM, "386": elf.EM_386, "riscv64": elf.EM_RISCV}
	machine, ok := want[arch]
	if !ok || f.Machine != machine {
		return fmt.Errorf("runtime Qt para %s incompatible con %s; recompila con QTRUNTIME=1 en este equipo", f.Machine, arch)
	}
	return nil
}
