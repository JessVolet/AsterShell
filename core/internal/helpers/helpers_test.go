package helpers

import (
	"bufio"
	"fmt"
	"github.com/godbus/dbus/v5"
	"image"
	"image/color"
	"image/png"
	"net"
	"os"
	"os/exec"
	"path/filepath"
	"testing"

	"golang.org/x/sys/unix"
)

func TestCoverCrop(t *testing.T) {
	for _, tc := range []struct {
		b    image.Rectangle
		w, h int
		want image.Rectangle
	}{
		{image.Rect(0, 0, 400, 200), 100, 100, image.Rect(100, 0, 300, 200)},
		{image.Rect(0, 0, 200, 400), 100, 100, image.Rect(0, 100, 200, 300)},
		{image.Rect(0, 0, 200, 200), 100, 100, image.Rect(0, 0, 200, 200)},
	} {
		if got := coverCrop(tc.b, tc.w, tc.h); got != tc.want {
			t.Fatalf("got %v want %v", got, tc.want)
		}
	}
}

func TestParseHardwareProcData(t *testing.T) {
	if got := parseCPUModel("processor: 0\nHardware: ARM Generic\nmodel name: Test CPU\n"); got != "Test CPU" {
		t.Fatalf("CPU model = %q", got)
	}
	if got := parseCPUModel("Hardware: ARM Generic\n"); got != "ARM Generic" {
		t.Fatalf("CPU fallback = %q", got)
	}
	memory := parseMemoryInfo("MemTotal: 2048 kB\nMemFree: 512 kB\nMemAvailable: 1024 kB\n")
	if memory.TotalBytes != 2*1024*1024 || memory.AvailableBytes != 1024*1024 {
		t.Fatalf("memory = %+v", memory)
	}
	fallback := parseMemoryInfo("MemTotal: 2048 kB\nMemFree: 512 kB\nBuffers: 128 kB\nCached: 256 kB\n")
	if fallback.AvailableBytes != 896*1024 {
		t.Fatalf("fallback available memory = %d", fallback.AvailableBytes)
	}
}

func TestReadDisksAndMountHelpers(t *testing.T) {
	root := t.TempDir()
	sysBlock := filepath.Join(root, "sysblock")
	if err := os.MkdirAll(sysBlock, 0700); err != nil {
		t.Fatal(err)
	}
	disk := filepath.Join(root, "device", "sda")
	for path, value := range map[string]string{
		filepath.Join(disk, "size"):                "100",
		filepath.Join(disk, "removable"):           "1",
		filepath.Join(disk, "queue", "rotational"): "0",
		filepath.Join(disk, "device", "model"):     "Test Disk\n",
	} {
		if err := os.MkdirAll(filepath.Dir(path), 0700); err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile(path, []byte(value), 0600); err != nil {
			t.Fatal(err)
		}
	}
	if err := os.Symlink(disk, filepath.Join(sysBlock, "sda")); err != nil {
		t.Fatal(err)
	}
	disks := readDisks(sysBlock)
	if len(disks) != 1 || disks[0].Name != "sda" || disks[0].Model != "Test Disk" ||
		disks[0].SizeBytes != 100*512 || !disks[0].Removable || disks[0].Rotational ||
		!disks[0].RotationalKnown {
		t.Fatalf("disks = %+v", disks)
	}
	if got := unescapeMountField(`/media/Game\040Drive`); got != "/media/Game Drive" {
		t.Fatalf("unescaped path = %q", got)
	}
	if !isPseudoFilesystem("tmpfs") || isPseudoFilesystem("ext4") {
		t.Fatal("filesystem classification is incorrect")
	}
	if !isVirtualBlockDevice("zram0") || isVirtualBlockDevice("nvme0n1") {
		t.Fatal("block-device classification is incorrect")
	}
}
func TestRenderArtAndCache(t *testing.T) {
	t.Setenv("XDG_CACHE_HOME", t.TempDir())
	path := filepath.Join(t.TempDir(), "cover.png")
	im := image.NewRGBA(image.Rect(0, 0, 200, 100))
	for y := 0; y < 100; y++ {
		for x := 0; x < 200; x++ {
			im.Set(x, y, color.RGBA{uint8(x), uint8(y), 0, 255})
		}
	}
	f, err := os.Create(path)
	if err != nil {
		t.Fatal(err)
	}
	if err = png.Encode(f, im); err != nil {
		t.Fatal(err)
	}
	f.Close()
	if err = renderArt([]string{fileURL(path), "80", "60", "8"}); err != nil {
		t.Fatal(err)
	}
	dir, _ := cacheDir("rendered-art")
	entries, _ := os.ReadDir(dir)
	if len(entries) != 1 {
		t.Fatalf("cache entries %d", len(entries))
	}
	result, err := readImage(filepath.Join(dir, entries[0].Name()))
	if err != nil {
		t.Fatal(err)
	}
	if result.Bounds().Dx() != 80 || result.Bounds().Dy() != 60 {
		t.Fatal(result.Bounds())
	}
	_, _, _, alpha := result.At(0, 0).RGBA()
	if alpha != 0 {
		t.Fatal("mask corner should be transparent")
	}
	if err = renderArt([]string{fileURL(path), "80", "60", "8"}); err != nil {
		t.Fatal(err)
	}
}
func TestCloseInhibitor(t *testing.T) {
	var fds [2]int
	if err := unix.Pipe(fds[:]); err != nil {
		t.Fatal(err)
	}
	defer unix.Close(fds[0])
	s := sleepService{inhibitor: fds[1]}
	s.closeInhibitor()
	if s.inhibitor != -1 {
		t.Fatal("inhibitor remains")
	}
	if _, err := unix.FcntlInt(uintptr(fds[1]), unix.F_GETFD, 0); err != unix.EBADF {
		t.Fatalf("fd not closed: %v", err)
	}
}
func TestUpdateInspectRejectsDirtyAndWrongBranch(t *testing.T) {
	if _, err := exec.LookPath("git"); err != nil {
		t.Skip(err)
	}
	root := t.TempDir()
	run := func(args ...string) {
		t.Helper()
		if _, err := git(root, args...); err != nil {
			t.Fatal(err)
		}
	}
	run("init", "-b", "main")
	run("config", "user.name", "Test")
	run("config", "user.email", "test@example.com")
	if err := os.WriteFile(filepath.Join(root, "file"), []byte("test"), 0600); err != nil {
		t.Fatal(err)
	}
	run("add", "file")
	run("commit", "-m", "initial")
	if _, err := inspect(root); err != nil {
		t.Fatal(err)
	}
	os.WriteFile(filepath.Join(root, "untracked"), []byte("keep"), 0600)
	if _, err := inspect(root); err == nil {
		t.Fatal("accepted dirty checkout")
	}
	os.Remove(filepath.Join(root, "untracked"))
	run("checkout", "-b", "other")
	if _, err := inspect(root); err == nil {
		t.Fatal("accepted non-main branch")
	}
}

func TestLogindInhibitorPrivateBus(t *testing.T) {
	if _, err := exec.LookPath("dbus-daemon"); err != nil {
		t.Skip(err)
	}
	daemon := exec.Command("dbus-daemon", "--session", "--nofork", "--print-address=1")
	stdout, err := daemon.StdoutPipe()
	if err != nil {
		t.Fatal(err)
	}
	if err = daemon.Start(); err != nil {
		t.Skip(err)
	}
	defer func() { _ = daemon.Process.Kill(); _ = daemon.Wait() }()
	line := bufio.NewScanner(stdout)
	if !line.Scan() {
		t.Skip("el entorno no permite iniciar D-Bus privado")
	}
	address := line.Text()
	bus, err := dbus.Connect(address)
	if err != nil {
		t.Fatal(err)
	}
	defer bus.Close()
	reply, err := bus.RequestName("org.freedesktop.login1", dbus.NameFlagDoNotQueue)
	if err != nil || reply != dbus.RequestNameReplyPrimaryOwner {
		t.Fatalf("name %v %v", reply, err)
	}
	var pipe [2]int
	if err = unix.Pipe(pipe[:]); err != nil {
		t.Fatal(err)
	}
	defer unix.Close(pipe[0])
	defer unix.Close(pipe[1])
	fake := &fakeLogin{fd: dbus.UnixFD(pipe[1])}
	if err = bus.Export(fake, dbus.ObjectPath("/org/freedesktop/login1"), "org.freedesktop.login1.Manager"); err != nil {
		t.Fatal(err)
	}
	client, err := dbus.Connect(address)
	if err != nil {
		t.Fatal(err)
	}
	defer client.Close()
	s := sleepService{auto: true, bus: client, inhibitor: -1, clients: map[net.Conn]bool{}}
	s.syncInhibitor()
	if s.inhibitor < 0 {
		t.Fatal("no se recibió el inhibidor")
	}
	fd := s.inhibitor
	s.sleeping = true
	s.syncInhibitor()
	if _, err = unix.FcntlInt(uintptr(fd), unix.F_GETFD, 0); err != unix.EBADF {
		t.Fatalf("inhibidor abierto: %v", err)
	}
	s.sleeping = false
	s.syncInhibitor()
	if s.inhibitor < 0 {
		t.Fatal("no se rearmó el inhibidor")
	}
	s.closeInhibitor()
}

type fakeLogin struct{ fd dbus.UnixFD }

func (f *fakeLogin) Inhibit(what, who, why, mode string) (dbus.UnixFD, *dbus.Error) {
	if what != "sleep" || mode != "delay" {
		return 0, dbus.MakeFailedError(fmt.Errorf("argumentos incorrectos"))
	}
	return f.fd, nil
}

func TestInstallRollbackAndBuildFailure(t *testing.T) {
	base := t.TempDir()
	source := filepath.Join(base, "source")
	if err := os.Mkdir(source, 0700); err != nil {
		t.Fatal(err)
	}
	run := func(dir string, args ...string) string {
		t.Helper()
		out, err := git(dir, args...)
		if err != nil {
			t.Fatal(err)
		}
		return out
	}
	run(source, "init", "-b", "main")
	run(source, "config", "user.name", "Test")
	run(source, "config", "user.email", "test@example.com")
	commit := func(value string) string {
		if err := os.WriteFile(filepath.Join(source, "file"), []byte(value), 0600); err != nil {
			t.Fatal(err)
		}
		run(source, "add", "file")
		run(source, "commit", "-m", value)
		return run(source, "rev-parse", "HEAD")
	}
	old := commit("first")
	local := filepath.Join(base, "local")
	run(base, "clone", source, local)
	next := commit("second")
	okBuild := func(string) error { return nil }
	failBuild := func(string) error { return fmt.Errorf("build failed") }
	if _, err := performUpdateFrom([]string{"install", "commits", next}, local, source, failBuild); err == nil {
		t.Fatal("expected build failure")
	}
	if head := run(local, "rev-parse", "HEAD"); head != old {
		t.Fatal(head)
	}
	if _, err := performUpdateFrom([]string{"install", "commits", next}, local, source, okBuild); err != nil {
		t.Fatal(err)
	}
	if head := run(local, "rev-parse", "HEAD"); head != next {
		t.Fatal(head)
	}
	if _, err := performUpdateFrom([]string{"rollback"}, local, source, failBuild); err == nil {
		t.Fatal("expected rollback build failure")
	}
	if head := run(local, "rev-parse", "HEAD"); head != next {
		t.Fatal(head)
	}
	if _, err := performUpdateFrom([]string{"rollback"}, local, source, okBuild); err != nil {
		t.Fatal(err)
	}
	if head := run(local, "rev-parse", "HEAD"); head != old {
		t.Fatal(head)
	}
}
