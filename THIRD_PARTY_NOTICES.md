# Third-party notices

`quickshell/Motion/ContainerGeometry.js` is from Dux Shell's DuxConsole container motion
implementation.

Source: https://github.com/duxlabs-dev/dux-shell

Copyright (c) 2025 Avenge Media LLC. The MIT license is included in
`licenses/dux-shell-MIT.txt`.

The Material UI switch interaction was used as visual reference from
https://github.com/ps2string/quickshell-materialui (MIT, copyright (c) 2026 string2api).

Material icons are from `@material-design-icons/svg` 0.14.15 (Apache-2.0). The original SVGs and license are included in `assets/icons/material-design-icons-0.14.15-svg.zip`. See `licenses/material-design-icons-Apache-2.0.txt` and `docs/icons/README.md`.

The platform illustrations in `assets/platforms/` are from
[RetroArch Assets Dot-art](https://github.com/libretro/retroarch-assets/tree/master/xmb/dot-art/png).
The upstream [credits](https://github.com/libretro/retroarch-assets/blob/master/xmb/dot-art/README.md)
identify Yoshi-kun, Tatsuya79 and other contributors. The project distributes
its assets under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
The PNGs are unchanged and renamed for platform lookup. See
`licenses/retroarch-assets-CC-BY-4.0.txt`. Console names and marks belong to
their respective owners.

## DCommon

`quickshell/DCommon/` vendors [Dux QML Common](https://github.com/duxlabs-dev/dux-qml-common)
at commit `5ebb9d476fee16d557db1a005c957b05537b210e` under the MIT license.
The upstream license is included in `quickshell/DCommon/LICENSE`.
The V-Shell theme adapter lives in `quickshell/Services/dux/DuxThemeBridge.qml`.

## Dux Shell Starter and runtime

The shell supervisor, embedded UI packaging and optional runtime build follow
[Dux Shell Starter](https://github.com/duxlabs-dev/dux-shell-starter) at
`4dee51cd3d94d5c3ab58b9410bd950fe07ce1d59`.
Its MIT license is in `licenses/dux-shell-starter-MIT.txt`.
The Go module uses [dux-go](https://github.com/duxlabs-dev/dux-go)
at `4c34faf8f642` under the MIT license in `licenses/dux-go-MIT.txt`.
The optional native runtime build uses
[dux-qt-runtime](https://github.com/duxlabs-dev/dux-qt-runtime)
at `1e4dee0527af4718b30093e6d2d5c5992ed857b3`, licensed LGPL-3.0.
Distributors embedding the native runtime must comply with its license and
the licenses of the linked dependencies.
