# Integración con Dconsole y DuxConsole

## Estructura

Dconsole es el servicio Go y DuxConsole es el frontend de referencia para DMS.
AsterShell consume el protocolo IPC v1 de Dconsole sin depender de DMS.

- `quickshell/Services/Dconsole/DconsoleClient.qml` mantiene una conexión Unix NDJSON, correlaciona respuestas, recibe eventos y reconecta. Los cambios de sesión actualizan la sesión y los metadatos del juego.
- `quickshell/Modules/Library/LibraryView.qml` ofrece búsqueda, paginación, portadas, favoritos y lanzamiento. `quickshell/Modules/SystemCenter/SessionHistory.qml` muestra sesiones recientes.
- `quickshell/Widgets/SessionOverlay.qml` reúne los controles, el volumen, los logros y la confirmación de salida. Comparte tema, controles y tokens de movimiento con la shell.
- `quickshell/Modules/Game/GameOverlayWindow.qml` presenta el overlay mediante layer shell en Wayland. La vista previa se dibuja dentro de la ventana de la shell.
- Configuración de Dconsole incluye una pantalla de tareas que consulta su estado y permite ejecutarlas o cancelarlas mediante IPC. Los comandos se configuran en Dconsole y requieren reiniciar el daemon para aplicarse. La interfaz no recibe los argumentos ni el directorio de ejecución.

La inspiración de DuxConsole incluye la separación entre servicios, pantallas y componentes, las capas de interacción y los controles con estados visuales. La implementación de esta integración es propia. El repositorio local de Dconsole no declara una licencia de proyecto en su raíz. Conviene aclararla antes de redistribuir código suyo. Se conserva la atribución existente de los recursos derivados de Dux Shell.

## Uso

Con el daemon de Dconsole ejecutándose, abre Biblioteca o Recientes. Se usa `$XDG_RUNTIME_DIR/dconsole.sock`. Para otra ruta establece `ASTER_DCONSOLE_SOCKET` al iniciar la shell.

F9 abre y cierra la vista de overlay. Escape o el botón B del mando cierran el menú o regresan a su nivel anterior. El mando requiere que Dconsole pueda capturar el dispositivo. El botón A activa la opción seleccionada y la cruceta navega. En Opciones, izquierda y derecha ajustan el volumen.

En la shell, la cruceta mueve el foco y A activa el elemento. B vuelve al nivel anterior, Y abre ajustes rápidos, X edita el inicio y Start abre el overlay. Los deslizadores admiten izquierda y derecha. La entrada de Dconsole se dirige a la shell cuando su ventana tiene el foco. Sin Dconsole se intenta leer el mando mediante evdev, si hay permisos.

Para presentar el overlay encima de juegos en un compositor Wayland compatible con `wlr-layer-shell`, inicia la shell con

```bash
ASTER_GAME_OVERLAY=1 ./AsterShell/dev/run-shell.sh
```

El overlay externo cubre la pantalla elegida por el compositor. La captura cierra el overlay antes de solicitar la imagen a Dconsole. Salir solicita detener únicamente la sesión registrada y pide confirmación. Los logros requieren una asociación de RetroAchievements y credenciales configuradas en Dconsole.

Para abrirlo desde otra terminal

```bash
vshell ipc call vshell toggle
```

En desarrollo, usa `./core/bin/vshell ipc call vshell toggle` desde AsterShell.

Para usar el botón Guide de Dconsole, configura `gamepad.overlay_toggle_cmd` con ese comando en la configuración de Dconsole y reinicia el daemon si tu versión lo requiere. El valor predeterminado apunta a DMS. Mientras el overlay está abierto, Dconsole suprime su propio disparador Guide y captura el mando. Usa B o Escape para cerrarlo.

## Sesión de prueba anidada

Desde la raíz del espacio de trabajo, en una sesión Wayland

```bash
./AsterShell/dev/run-niri.sh
ASTER_NIRI_DEMO=1 ./AsterShell/dev/run-niri.sh
```

La segunda opción inicia un juego de prueba mediante Dconsole. El lanzador crea un directorio de ejecución privado para niri y otro daemon con su propio socket y base de datos. Los datos de prueba quedan en `AsterShell/.dev-state/niri/`. El overlay se abre con Mod+Shift+Space y la sesión se cierra con Mod+Shift+E. F9 también funciona cuando la shell tiene el foco.

La captura del overlay usa el ID de la ventana de juego registrada en el niri anidado. Se guarda en `.dev-state/niri/captures/`. Los lanzamientos por URI se bloquean en esta sesión porque podrían activar aplicaciones de la sesión anfitriona, como Steam.

Los dispositivos físicos de entrada se comparten con el anfitrión. Por defecto se evita la captura exclusiva del mando desde el overlay en la sesión de prueba. `ASTER_NIRI_GRAB_GAMEPAD=1` habilita esa captura y puede interferir con la sesión principal. No se ha verificado un mando físico.

## Verificación

```bash
cd AsterShell
node --test tests/*.test.cjs
python3 tests/dconsole_ipc_test.py
```

La prueba IPC crea un servidor Unix temporal con respuestas simuladas. Requiere permisos para sockets locales y Quickshell instalado. La presentación sobre un juego real requiere una sesión Wayland y un daemon configurado.

`make real-library-test` comprueba también la consulta, ejecución y cancelación de tareas con Dconsole real en una caja aislada y una configuración temporal.
