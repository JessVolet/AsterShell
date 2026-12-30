package backend

import (
	"bufio"
	"context"
	"encoding/json"
	"net"
	"os"
	"path/filepath"
	"testing"
	"time"
)

func TestSoftwareIPC(t *testing.T) {
	dir, err := os.MkdirTemp("/tmp", "aster-ipc-")
	if err != nil {
		t.Fatal(err)
	}
	defer os.RemoveAll(dir)
	t.Setenv("XDG_RUNTIME_DIR", dir)
	t.Setenv("XDG_STATE_HOME", dir)
	t.Setenv("PATH", dir)
	if err = os.WriteFile(filepath.Join(dir, "flatpak"), []byte("#!/bin/sh\nprintf 'org.example.Game\\tGame\\t1\\tfedora\\tsystem\\n'\n"), 0700); err != nil {
		t.Fatal(err)
	}
	server, err := Start(context.Background(), "aster-test", "test")
	if err != nil {
		t.Fatal(err)
	}
	defer server.Close()
	conn, err := net.Dial("unix", server.SocketPath())
	if err != nil {
		t.Fatal(err)
	}
	defer conn.Close()
	_ = conn.SetDeadline(time.Now().Add(5 * time.Second))
	enc, dec := json.NewEncoder(conn), json.NewDecoder(bufio.NewReader(conn))
	var capabilities map[string]any
	if err := dec.Decode(&capabilities); err != nil || capabilities["apiVersion"] != float64(1) {
		t.Fatalf("capabilities: %v %v", capabilities, err)
	}
	call := func(id int, method string, params map[string]any) map[string]any {
		t.Helper()
		if err := enc.Encode(map[string]any{"id": id, "method": method, "params": params}); err != nil {
			t.Fatal(err)
		}
		var response map[string]any
		if err := dec.Decode(&response); err != nil {
			t.Fatal(err)
		}
		if response["id"] != float64(id) {
			t.Fatalf("wrong response: %v", response)
		}
		return response
	}
	result := call(1, "software.catalog", map[string]any{"mode": "installed"})
	payload, ok := result["result"].(map[string]any)
	if !ok {
		t.Fatal(result)
	}
	items, ok := payload["items"].([]any)
	if !ok || len(items) != 1 {
		t.Fatal(result)
	}
	if r := call(2, "software.start", map[string]any{"kind": "install", "appId": "org.example.Game"}); r["error"] == nil {
		t.Fatal("unconfirmed mutation accepted")
	}
	if r := call(3, "software.cancel", map[string]any{"id": "x"}); r["error"] == nil {
		t.Fatal("unconfirmed cancellation accepted")
	}
	if r := call(4, "software.operations", nil); r["result"] == nil {
		t.Fatal(r)
	}
}
