// Package backend provides the small shell lifecycle IPC surface.
// Dconsole remains responsible for games, sessions, scraping and input.
package backend

import (
	"context"
	"log"

	"github.com/duxlabs-dev/dux-go/ipc"
)

type Backend struct {
	server *ipc.Server
	done   chan error
	cancel context.CancelFunc
}

func Start(ctx context.Context, appID, version string) (*Backend, error) {
	ctx, cancel := context.WithCancel(ctx)
	routes := ipc.NewMux()
	routes.Handle("version", func(_ context.Context, w *ipc.ConnWriter, req ipc.Request, _ *ipc.Subscriber) {
		w.Respond(req.ID, map[string]any{"version": version, "apiVersion": 1})
	})
	capabilities := []string{"version"}
	registerDesktopApps(routes)
	capabilities = append(capabilities, "apps")
	if err := registerSoftware(routes); err != nil {
		log.Printf("software: %v", err)
	} else {
		capabilities = append(capabilities, "software")
	}
	b := &Backend{done: make(chan error, 1), cancel: cancel}
	b.server = ipc.NewServer(ipc.Config{
		AppName: appID, APIVersion: 1, Capabilities: capabilities,
	}, routes.ServeIPC)
	if err := b.server.Listen(); err != nil {
		cancel()
		return nil, err
	}
	go func() { b.done <- b.server.Serve(ctx) }()
	return b, nil
}

func (b *Backend) SocketPath() string { return b.server.SocketPath() }
func (b *Backend) Done() <-chan error { return b.done }
func (b *Backend) Close() {
	b.cancel()
	b.server.Close()
}
