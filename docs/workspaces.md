# Espacios de trabajo de Niri

La configuración de Niri declara cuatro espacios permanentes.

| Nombre | Uso |
| --- | --- |
| `inicio` | Ventana de Aster Shell |
| `apps` | Aplicaciones iniciadas desde la shell |
| `steam-bp` | Steam Big Picture dentro de Gamescope |
| `juegos` | Juegos iniciados desde la biblioteca mediante Dconsole |

## Activación

La configuración de desarrollo incluye `dev/niri-workspaces.kdl`.
Para una sesión nativa, añadir al nivel superior de `~/.config/niri/config.kdl`

```kdl
include "~/Projects/AsterShell/dev/niri-workspaces.kdl"
```

Ajustar la ruta al checkout local y validar con `niri validate`.
Evitar reglas contradictorias de apertura para Aster Shell y RetroArch.
La shell necesita heredar `NIRI_SOCKET` y `VSHELL_EXECUTABLE`.

## Comportamiento

Al iniciar un juego desde Aster Shell se enfoca `juegos` antes de solicitar el
lanzamiento a Dconsole. Al terminar la sesión registrada se vuelve a `inicio`
si el usuario sigue en `juegos`. Si el usuario cambió de espacio se conserva su
selección. Un error de lanzamiento también intenta recuperar Inicio.

Las aplicaciones lanzadas desde Inicio se abren con `gtk-launch` desde
`apps`. El acceso Steam Big Picture del Centro de Control requiere
`gamescope`, `steam` y una sesión Niri. Ejecuta
`gamescope -e -- steam -gamepadui`. Si faltan ejecutables, muestra un error y
no cambia de espacio. El proceso de Gamescope se cierra desde su propia interfaz.

El monitor `dev/aster-workspace-return.py` escucha los eventos de Niri. Al
cerrarse la última ventana de `apps` o `steam-bp`, enfoca Aster si el usuario
sigue en ese espacio. Si cambió de espacio, conserva su selección. El atajo
`Mod+Escape` permite volver a Aster en cualquier momento. La configuración de
desarrollo inicia el monitor con Niri. En sesiones nativas se debe añadir el
monitor y el atajo a la configuración de sesión usando la ruta instalada.

En la RP5, el botón Guide de Dconsole ejecuta
`session/guide-action.py`. Desde una ventana externa cierra la superposición
de Aster y enfoca su ventana en Niri. Si Aster ya tiene el foco, alterna la
superposición. El comando instalado se configura en
`gamepad.overlay_toggle_cmd` de Dconsole. El código fuente está en
`dev/aster-guide-action.py`.

## Entrega de pantalla en ArmadaOS

Si `armada-splash` conserva DRM master, Niri puede arrancar sin salida
gráfica aunque su IPC y la ventana de Aster existan. En ArmadaOS se instala
`dev/systemd/aster-session.service.d/drm-handoff.conf` como drop-in de
`aster-session.service` para detener el splash temprano antes de iniciar
Niri. Tras instalarlo se ejecuta `systemctl daemon-reload`.

Para diagnosticarlo, comprobar `niri msg --json outputs` y los registros
de Niri y `armada-splash-early.service`. Una salida activa presenta
`current_mode` y `logical` con valores. Este ajuste corresponde a ArmadaOS.

Las reglas iniciales asignan Aster Shell y RetroArch por identificador y Steam
Big Picture por título. Los lanzamientos externos a la shell siguen las reglas
de Niri y el espacio activo. Un juego que reutilice una ventana existente o
que cambie de identificador puede necesitar una regla adicional. El título de
Steam depende de la versión y el idioma. Verificarlo con
`niri msg --json windows` antes de ajustar la regla.

## Diagnóstico

```bash
niri msg --json workspaces
niri msg --json windows
vshell helper workspace focus inicio
```

El último comando usa el helper oculto de desarrollo. El menú de la shell y
la biblioteca ejecutan el helper mediante `VSHELL_EXECUTABLE`.
