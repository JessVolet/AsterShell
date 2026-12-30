# Build notes

Aster Shell is an experimental Linux project. The interface uses QML and the supervisor uses Go. The project targets Wayland, with optional Niri and Dconsole integrations.

## Build

Install Go 1.27.3, Make, Qt/Quickshell and the dependencies for your environment. The default build embeds the QML source and expects the Dux Qt runtime library under `core/internal/qtruntimeembed/lib/`. See the [Dux runtime build instructions](https://github.com/duxlabs-dev/dux-qt-runtime/blob/1e4dee0527af4718b30093e6d2d5c5992ed857b3/BUILD.md) for that library's dependencies.

```bash
make build
./core/bin/vshell run
```

For development using the local QML files, run `./dev/run-shell.sh` in a compatible Wayland session. The nested Niri launcher is `./dev/run-niri.sh`.

## Checks

```bash
make test
make quick-test
```

Some tests require Qt tools or a graphical session. The port inventory checks may fail while migration records are incomplete.

## Further reading

The [application architecture notes](infraestructura-apps.md), [workspace notes](workspaces.md), and other design documents are primarily in Spanish. Hardware features depend on available system services and permissions.
