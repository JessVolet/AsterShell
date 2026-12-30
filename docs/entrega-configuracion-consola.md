# Entrega de Configuración de consola

## Rutas y proveedores

| Ruta | Estado y proveedor |
| --- | --- |
| Apariencia, superficies y accesibilidad | StateStore y FramePreferences guardan preferencias de la shell. |
| Pantalla | Escala local en StateStore. Niri enumera modos y el supervisor Go revierte pruebas sin confirmar. logind controla retroiluminación cuando existe. |
| Indicadores, isla y notificaciones | StateStore guarda preferencias. El servidor de avisos es opcional. El historial permanece en sesión y las reglas usan el nombre de aplicación. |
| Mandos, perfiles, remapeo y háptica | Dconsole mediante IPC. La captura de prueba se libera al cerrar la conexión dedicada. Los perfiles nuevos parten de una copia de un perfil existente. |
| Audio y reproducción | PipeWire y MPRIS según disponibilidad. |
| Red y Bluetooth | NetworkManager mediante nmcli y BlueZ mediante bluetoothctl. Los secretos se introducen por la entrada del proceso. |
| Energía y seguridad | Servicios de energía y bloqueo de la shell, logind. La política global de inactividad se consulta en modo lectura. |
| Fecha y hora | Formato local de la shell. timedatectl aplica cambios de zona sujetos a autorización del sistema. |
| Hardware y almacenamiento | Lectura local de /proc, /sys y statfs. Las rutas de biblioteca proceden de Dconsole. UDisks monta y desmonta volúmenes extraíbles autorizados. |
| Biblioteca, capturas e integraciones | Dconsole por IPC. La sincronización y las acciones de captura se solicitan explícitamente. |
| V-Shell y Dconsole | Versión, registros, actualizaciones y herramientas de diagnóstico según el proveedor. |

## Recuperación

- Si un modo de pantalla queda ilegible, esperar 15 segundos. El proceso de
  vigilancia intenta restaurar el modo anterior. Si Niri se desconecta, revisar
  la configuración de salida desde una sesión de recuperación.
- Si falla el remapeo, cancelar la prueba o dejar vencer su plazo. Verificar
  que el mando vuelve al perfil anterior antes de iniciar un juego.
- Si un proveedor no está disponible, revisar su servicio y los registros de
  V-Shell. La configuración local permanece disponible.
- La validación de bloqueo, reanudación, permisos y periféricos requiere una
  RP5 real. No se han ejecutado cambios de pantalla, brillo, autenticación ni
  suspensión como parte de las pruebas automáticas.

## Pruebas

Ejecutar `go test ./...` desde core, `node --test tests/*.test.cjs`
desde la raíz y `python3 tests/system_center_smoke.py` en una sesión de
pruebas que permita sockets Unix. El último comando utiliza una shell
sin pantalla y un Dconsole simulado.
