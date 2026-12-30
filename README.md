# Aster Shell

**An experimental Linux handheld console shell.**

A QML interface and Go backend exploring how games, applications, and system controls can live together in a controller- and touch-friendly console experience. The project was built with the Retroid Pocket 5 in mind.

## Retroid Pocket 5 experience

I tried Aster Shell on a Retroid Pocket 5 running ArmadaOS. In informal use, with a song playing in the background, performance felt similar to SteamOS and better than Android. This was a subjective impression, without benchmark measurements.

It was pleasant to use overall. Some calculations still need optimization, and the frame and launcher state handling could be smoother.

## THIS IS VIBE CODING

**It started as a project written by hand. Somewhere along the way I started vibe coding, and this came out of it.** It was an experiment, with plenty of patience, testing, and unfinished edges.

This is not a release. I might come back to it someday, whether through more vibe coding, a rewrite, or a little of both. I honestly don't know yet. For now, it remains an experiment. It can feel sluggish and could be much smoother.

**If vibe coding disgusts you, spare yourself the criticism and don't try it.** If anything here is useful to you, feel free to take it, study it, and adapt it, while respecting third-party licenses.

## Screenshots

Captured in an isolated test compositor using demo data. The current interface is in Spanish. The library contains fictional games.

![Aster Shell home](docs/screenshots/home.png)

| Library | Quick menu |
| --- | --- |
| ![Library](docs/screenshots/library.png) | ![Quick menu](docs/screenshots/quick-menu.png) |

## What was explored

- An editable home screen, wallpapers, color palettes, and an adaptable frame.
- A game library, application launching, and integrated system apps.
- Settings, a control center, on-screen indicators, and a virtual keyboard.
- Controller, touch, and keyboard navigation.
- Experimental integration with Niri, Dconsole, and Linux system services.

Availability depends on hardware, the compositor, and installed services. Some features are incomplete. There is no support or guarantee that it will work on your device.

## Exploring the code

`quickshell/` contains the QML interface, `core/` the Go supervisor and services, `dev/` the development tools, and `tests/` the tests. Design notes and integration details are in `docs/`, mostly in Spanish.

To explore the Linux build, you need Go 1.27.3, Make, Qt/Quickshell, and a compatible Wayland compositor. The embedded native runtime profile also requires the matching Dux Qt library. See the [build notes](docs/build-guide.md) and [application integration notes](docs/infraestructura-apps.md) before attempting an installation.

```bash
make build
./core/bin/vshell run
```

For development with the repository's QML files, use `./dev/run-shell.sh`. Hardware integrations require their own services and permissions.

## Credits and licenses

Project-owned code is offered under [MIT](LICENSE). The project incorporates Dux components, Material icons, and RetroArch assets. Their credits and licenses are preserved in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md), `licenses/`, and the corresponding directories. Check those terms before reusing assets.
