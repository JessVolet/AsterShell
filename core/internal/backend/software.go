package backend

import (
	"context"
	"fmt"
	"os"
	"path/filepath"
	"time"

	"github.com/JessVolet/AsterShell/core/internal/software"
	"github.com/duxlabs-dev/dux-go/ipc"
)

func registerSoftware(routes *ipc.Mux) error {
	base := os.Getenv("XDG_STATE_HOME")
	if base == "" {
		home, err := os.UserHomeDir()
		if err != nil {
			return err
		}
		base = filepath.Join(home, ".local", "state")
	}
	service, err := software.New(filepath.Join(base, "vshell", "software"), nil)
	if err != nil {
		return err
	}
	routes.Handle("software.status", func(ctx context.Context, w *ipc.ConnWriter, req ipc.Request, _ *ipc.Subscriber) {
		ctx, cancel := context.WithTimeout(ctx, 8*time.Second)
		defer cancel()
		w.Respond(req.ID, service.Snapshot(ctx))
	})
	routes.Handle("software.operations", func(_ context.Context, w *ipc.ConnWriter, req ipc.Request, _ *ipc.Subscriber) {
		w.Respond(req.ID, map[string]any{"operations": service.Operations()})
	})
	routes.Handle("software.atomic-check", func(ctx context.Context, w *ipc.ConnWriter, req ipc.Request, _ *ipc.Subscriber) {
		ctx, cancel := context.WithTimeout(ctx, 120*time.Second)
		defer cancel()
		result, err := service.CheckAtomic(ctx)
		if err != nil {
			w.RespondError(req.ID, err.Error())
			return
		}
		w.Respond(req.ID, result)
	})
	routes.Handle("software.details", func(ctx context.Context, w *ipc.ConnWriter, req ipc.Request, _ *ipc.Subscriber) {
		ctx, cancel := context.WithTimeout(ctx, 20*time.Second)
		defer cancel()
		result, err := service.Details(ctx, req.GetOr("appId", ""), req.GetOr("remote", ""))
		if err != nil {
			w.RespondError(req.ID, err.Error())
			return
		}
		w.Respond(req.ID, result)
	})
	routes.Handle("software.permissions", func(ctx context.Context, w *ipc.ConnWriter, req ipc.Request, _ *ipc.Subscriber) {
		ctx, cancel := context.WithTimeout(ctx, 12*time.Second)
		defer cancel()
		result, err := service.Permissions(ctx, req.GetOr("appId", ""), req.GetOr("remote", ""), req.GetOr("scope", ""))
		if err != nil {
			w.RespondError(req.ID, err.Error())
			return
		}
		w.Respond(req.ID, map[string]any{"permissions": result})
	})
	routes.Handle("software.catalog", func(ctx context.Context, w *ipc.ConnWriter, req ipc.Request, _ *ipc.Subscriber) {
		ctx, cancel := context.WithTimeout(ctx, 60*time.Second)
		defer cancel()
		items, err := service.Catalog(ctx, req.GetOr("mode", ""), req.GetOr("query", ""))
		if err != nil && len(items) == 0 {
			w.RespondError(req.ID, err.Error())
			return
		}
		service.AttachIcons(items)
		result := map[string]any{"items": items}
		if err != nil {
			result["warning"] = err.Error()
		}
		w.Respond(req.ID, result)
	})
	routes.Handle("software.start", func(_ context.Context, w *ipc.ConnWriter, req ipc.Request, _ *ipc.Subscriber) {
		if !req.GetOr("confirmed", false) {
			w.RespondError(req.ID, "Se requiere confirmación")
			return
		}
		op, err := service.Start(req.GetOr("kind", ""), req.GetOr("appId", ""), req.GetOr("remote", ""), req.GetOr("scope", ""))
		if err != nil {
			w.RespondError(req.ID, err.Error())
			return
		}
		w.Respond(req.ID, op)
	})
	routes.Handle("software.cancel", func(_ context.Context, w *ipc.ConnWriter, req ipc.Request, _ *ipc.Subscriber) {
		if !req.GetOr("confirmed", false) {
			w.RespondError(req.ID, "Se requiere confirmación")
			return
		}
		if err := service.Cancel(req.GetOr("id", "")); err != nil {
			w.RespondError(req.ID, err.Error())
			return
		}
		w.Respond(req.ID, map[string]any{"cancelling": true})
	})
	if service == nil {
		return fmt.Errorf("servicio de software no disponible")
	}
	return nil
}
