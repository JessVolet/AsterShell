# Capacidades de configuración

Inventario de código local para C01. La disponibilidad real depende de los
servicios de Astra OS y del hardware. La validación física queda pendiente.

| Área | Proveedor y evidencia | Lectura y escritura actual | Adaptación |
| --- | --- | --- | --- |
| Apariencia | StateStore, FramePreferences, ShellSettings, SurfaceSettings | Preferencias locales de tema, fondo y superficies | Reutilizar persistencia y vista previa. Migrar sin perder valores. |
| Accesibilidad | StateStore, GamepadInput, GamepadRouter | Escala, movimiento reducido, respuesta háptica y depuración | Comprobar foco y escala en todas las páginas. |
| Pantallas | ShellSettings, Viewport | Escala de interfaz y pantalla completa | Modos de salida y orientación requieren API del compositor y reversión. |
| Brillo | Centro de control | Disponibilidad dependiente del proveedor | Verificar escritura en dispositivo y conectar eventos al OSD. |
| Energía | PowerService, UPower, SleepLockService | Batería y estado; bloqueo al suspender según servicio | Perfiles, inactividad y límites de carga requieren capacidades verificadas. |
| Hardware | UPower, servicios de audio y entrada; `vshell helper hardware` lee `/proc`, `/sys` y montajes del proceso | `HardwarePage.qml`: modelo/arquitectura/núcleos CPU, memoria, discos y volúmenes; lectura bajo demanda y actualización | Solo lectura, sin escritura ni reversión. Errores parciales se anuncian; no informa temperatura ni capacidades específicas del fabricante. La página aún no está conectada a una ruta de `SystemCenter`. |
| Almacenamiento | `vshell helper hardware` consulta `/sys/block`, `/proc/self/mounts` y `statfs`; Dconsole conserva las rutas de biblioteca | Inventario de discos detectados y espacio total/libre por volumen montado | Solo lectura, sin escritura ni reversión. Aún no cruza los puntos de montaje con las rutas de biblioteca de Dconsole; expulsión/montaje requieren un servicio autorizado. |
| Mando | DconsoleClient, GamepadInput, HapticService | Botones, vibración y configuración por IPC | Página de dispositivos y prueba con captura temporal. Perfiles por dispositivo y recuperación. |
| Audio | AudioService, PipeWire | Volumen y silencio de salida | Ampliar dispositivos de entrada y salida y prueba de sonido según capacidades. |
| Multimedia | PlayerService, MediaSession, MPRIS | Estado y comandos según reproductor | Mostrar controles admitidos. Identificar claramente la demostración sin reproductor. |
| Red | NetworkControl, NetworkPage, NetworkManager | Estado y activación Wi-Fi, flujo de conexión | Completar errores y reconexión. Verificar proveedor Bluetooth, Ethernet y VPN. |
| Notificaciones | NotificationFeed, StateStore | Servidor opcional y No molestar | Separar historial y visibilidad de avisos. Revisar propiedad del servicio DBus. |
| Isla y centro | StatusSurface, centro de control, StateStore | Actividades y orden de accesos | Preferencias de visibilidad y acciones con datos compartidos. |
| OSD | Estado de audio y brillo | No se identificó una capa general | Eventos de cambios reales, duración configurable y cierre automático sin capturar entrada. |
| Seguridad | SleepLockService, secure-lock | Solicitud de bloqueo y estado de suspensión | Mantener autenticación del sistema y comprobar reanudación física. |
| Cuenta | Sistema operativo | No se identificó administración de cuentas | Mostrar cuenta actual. Escrituras mediante proveedor autorizado. |
| Fecha | SystemData, CalendarPage | Reloj y fecha locales | Formato configurable compartido. Zona horaria del sistema mediante servicio autorizado. |
| Acerca de | VShellPage, ShellUpdateMonitor | Versión, canal y consultas de actualización | Mostrar revisión instalada y errores de actualización por componente. |
| Biblioteca y capturas | DconsoleClient, GameCapture, LibraryView | Catálogo, arte, capturas según daemon | Formularios de rutas y estados de sincronización por IPC. |
| Integraciones | DconsoleSettings, DconsoleHooks | Configuración por IPC y credenciales | Formularios específicos para Steam, RetroAchievements y Discord. |

## Verificación por opción

Antes de habilitar una escritura nueva, identificar el método del proveedor y
comprobar su respuesta y la lectura posterior. Registrar el estado de carga,
error y desconexión. Una simulación permite validar navegación y presentación.
Los cambios de pantalla requieren reversión si se pierde confirmación. Los
ajustes de entrada requieren liberar la solicitud de captura al salir.

## Referencias

- `quickshell/Modules/SystemCenter/SystemCenter.qml`
- `quickshell/Modules/SystemCenter/ShellSettings.qml`
- `quickshell/Modules/SystemCenter/DconsoleSettings.qml`
- `quickshell/Services/System/`
- `quickshell/Services/Settings/`
- `quickshell/Services/Lock/SleepLockService.qml`
- [Auditoría de mandos](auditoria-mando-dconsole.md)
- [Plan de consola](plan-configuracion-consola.md)
