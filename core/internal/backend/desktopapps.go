package backend

import (
	"context"
	"github.com/JessVolet/AsterShell/core/internal/desktopapps"
	"github.com/duxlabs-dev/dux-go/ipc"
)

func registerDesktopApps(routes *ipc.Mux) {
	routes.Handle("apps.list", func(_ context.Context, w *ipc.ConnWriter, req ipc.Request, _ *ipc.Subscriber) {
		w.Respond(req.ID, map[string]any{"items": desktopapps.List()})
	})
}
