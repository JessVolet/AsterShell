package main

import (
	"bufio"
	"errors"
	"fmt"
	"net"
	"os"
	"os/exec"
	"os/signal"
	"path/filepath"
	"syscall"
	"testing"
)

func TestParseParams(t *testing.T) {
	params, err := parseParams([]string{"count=3", "enabled=true", "name=hello"})
	if err != nil || params["count"] != float64(3) || params["enabled"] != true || params["name"] != "hello" {
		t.Fatalf("unexpected params: %#v, %v", params, err)
	}
	if _, err := parseParams([]string{"invalid"}); err == nil {
		t.Fatal("expected invalid parameter to fail")
	}
}

func TestSupervisorPeerHelper(t *testing.T) {
	if os.Getenv("ASTER_TEST_PEER") != "1" {
		return
	}
	dir := os.Getenv("XDG_RUNTIME_DIR")
	base := filepath.Join(dir, fmt.Sprintf("vshell-%d", os.Getpid()))
	listener, err := net.Listen("unix", base+".sock")
	if err != nil {
		t.Fatal(err)
	}
	defer listener.Close()
	if err := os.WriteFile(base+".pid", []byte("1"), 0600); err != nil {
		t.Fatal(err)
	}
	signals := make(chan os.Signal, 1)
	signal.Notify(signals, syscall.SIGUSR1)
	fmt.Println("ready")
	<-signals
}

func TestSignalSupervisor(t *testing.T) {
	dir, err := os.MkdirTemp("", "aster-peer-")
	if err != nil {
		t.Fatal(err)
	}
	defer os.RemoveAll(dir)
	probe, err := net.Listen("unix", filepath.Join(dir, "probe.sock"))
	if errors.Is(err, syscall.EPERM) || errors.Is(err, syscall.EACCES) {
		t.Skip("Unix sockets are unavailable in this sandbox")
	}
	if err != nil {
		t.Fatal(err)
	}
	probe.Close()
	cmd := exec.Command(os.Args[0], "-test.run=^TestSupervisorPeerHelper$")
	cmd.Env = append(os.Environ(), "ASTER_TEST_PEER=1", "XDG_RUNTIME_DIR="+dir)
	cmd.Stderr = os.Stderr
	output, err := cmd.StdoutPipe()
	if err != nil {
		t.Fatal(err)
	}
	if err := cmd.Start(); err != nil {
		t.Fatal(err)
	}
	defer func() { _ = cmd.Process.Kill(); _ = cmd.Wait() }()
	scanner := bufio.NewScanner(output)
	if !scanner.Scan() || scanner.Text() != "ready" {
		t.Fatalf("peer did not become ready: %q (%v)", scanner.Text(), scanner.Err())
	}
	socket := filepath.Join(dir, fmt.Sprintf("vshell-%d.sock", cmd.Process.Pid))
	t.Setenv("VSHELL_SOCKET", socket)
	alias := filepath.Join(dir, "other.sock")
	if err := os.Symlink(socket, alias); err != nil {
		t.Fatal(err)
	}
	t.Setenv("VSHELL_SOCKET", alias)
	if err := signalSupervisor(syscall.SIGUSR1); err == nil {
		t.Fatal("expected an unrecognized socket to be rejected")
	}
	t.Setenv("VSHELL_SOCKET", socket)
	if err := signalSupervisor(syscall.SIGUSR1); err != nil {
		t.Fatal(err)
	}
	if err := cmd.Wait(); err != nil {
		t.Fatal(err)
	}
}
