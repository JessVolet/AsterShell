# Panel de estados de prueba

El panel funciona en un navegador fuera de Niri. Simula notificaciones, batería, audio,
red, reproducción y sesiones de juego en memoria. No modifica los servicios del equipo.

## Iniciar

Desde la raíz del proyecto:

```bash
python3 dev/state-panel/server.py
```

Abre http://127.0.0.1:8791/ . Usa Ctrl+C para detener el servidor.

## Conectar una sesión de prueba

Con el panel activo, desde una sesión Wayland:

```bash
ASTER_STATE_PANEL_URL=http://127.0.0.1:8791 ./dev/run-niri.sh
```

El lanzador anida Niri y conecta la shell al Dconsole simulado. Los cambios del
panel se reflejan en los controles de estado de AsterShell. El bloqueo real y el
servidor de notificaciones del host quedan desactivados en este modo. Las acciones
ajenas a los adaptadores simulados pueden seguir dependiendo del sistema, por lo
que conviene usar la sesión anidada.

El estado se reinicia al reiniciar el servidor o pulsar Restablecer en el panel.
Para probar el adaptador QML ejecuta `python3 tests/state_panel_smoke.py`.
