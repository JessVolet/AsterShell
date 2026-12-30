# Configuración de DuxShell y AsterShell

## Alcance

Auditoría de la copia local `/home/vsynlo/Proyectos/Self/Projects/dux-shell-plugins`
(revisión `a265f0a1a`, versión de shell `v2.2-beta`) y del árbol de trabajo de
AsterShell. La instancia gráfica activa identificada por Quickshell era
`dms-shell`. Se abrió su página de apariencia mediante IPC para observar la
base visual compartida. La fuente de referencia del análisis es la copia local
de DuxShell. La instancia abierta y esa copia pueden tener diferencias de versión.

La referencia principal es `quickshell/Common/SettingsTabs.qml` de DuxShell.
Cada página se contrastó con los archivos de `quickshell/Modules/Settings/`,
los destinos de `SystemCenter.qml` de AsterShell y sus adaptadores. No se importó
la configuración personal de Dux ni se modificaron sus servicios.

## Selección para una consola

| Área de Dux | Estado en AsterShell | Propuesta |
| --- | --- | --- |
| Apariencia, superficies, movimiento y accesibilidad | Tema, paletas, wallpaper, vidrio, escala y movimiento reducido existentes | Consolidar Apariencia y Accesibilidad. Añadir densidad y legibilidad solo con consumidores identificados. Mantener ajustes independientes de Frame, CardInicio y elementos. |
| Pantallas | Escala de interfaz y pantalla completa disponibles | Crear Pantallas con salida actual, resolución, frecuencia, orientación y brillo cuando el compositor exponga esas capacidades. Conservar la escala propia de la shell. Perfiles de salida después de validar aplicación y reversión. |
| Energía y batería | UPower, estado, autonomía y perfiles de energía disponibles según el sistema | Ampliar con tiempos de inactividad, suspensión y bloqueo previo usando logind. Mostrar salud y límites de carga únicamente si el hardware los informa y permite escribirlos. |
| Hardware | Datos parciales de batería, audio, radios y brillo en el centro rápido | Crear una página de información de dispositivo con CPU, RAM, almacenamiento y periféricos. Mostrar capacidades detectadas y origen de los datos. Los perfiles térmicos o TDP requieren adaptador específico del dispositivo. |
| Usuarios y cuentas | No hay administración de cuentas en el centro actual | Mostrar la cuenta de sesión y sus datos no sensibles. Evaluar AccountsService y polkit para administración explícita de cuentas. No guardar contraseñas ni elevar privilegios desde QML. |
| Seguridad y bloqueo | SleepLockService, vista de bloqueo y bloqueo al suspender | Agrupar bloqueo, comportamiento al suspender y apariencia del bloqueo. Mantener autenticación en el servicio seguro del sistema. Huella y llaves requieren soporte PAM verificado. |
| Fecha, hora y región | Reloj y calendario de la shell | Incorporar formato 12/24 h, segundos y primer día de semana. Separar zona horaria e idioma del sistema, que requieren servicios y permisos del sistema. |
| Acerca de | V-Shell muestra versión y actualizaciones | Ampliar con creador, versión, revisión instalada, licencias, entorno y estado de servicios. Mantener las actualizaciones en el mecanismo existente. |
| Sonido y multimedia | PipeWire, selección de dispositivos y volumen; MPRIS y controles rápidos | Separar Audio, Reproducción y Sonidos de interfaz. Añadir volumen de avisos, silencio y preescucha con servicio de audio. Mostrar reproductores disponibles y capacidades MPRIS. |
| Indicadores en pantalla (OSD) | Centro rápido y estados disponibles. No se identificó una capa OSD general en Aster | Crear avisos breves de volumen, brillo, silencio y perfil al detectar cambios reales. Ajustar duración, posición y eventos. Evitar capturar entrada y duplicar el control de volumen. |
| Dynamic Island / barra | StatusSurface y centro de control conectados al frame | Ajustar actividades visibles, posición compatible con el frame, orden y comportamiento de apertura. Mantener una sola fuente de estado. Evitar incorporar una barra de escritorio completa. |
| Notificaciones | NotificationFeed opcional, centro de avisos y preferencia No molestar | Completar duración, prioridad, ubicación y reglas por aplicación. Detectar propietario del servicio de notificaciones. Mantener historial independiente del estado No molestar. |
| Red y Bluetooth | NetworkManager y controles Bluetooth en el centro rápido | Consolidar Wi-Fi, dispositivos emparejados y estado de conexión. Evaluar Ethernet y VPN por capacidad. Mostrar errores y evitar registrar claves. |
| Entrada y mando | GamepadInput, navegación, hápticos y depuración | Mantener calibración y asignaciones en Dconsole cuando corresponda. Añadir sensibilidad o repetición local solo si existe un consumidor real. |
| Aplicaciones y biblioteca | Biblioteca, capturas, arte y adaptador Dconsole | Conservar las páginas propias de juegos. Evaluar aplicaciones en segundo plano y accesos de sesión como herramientas separadas. |
| Escritorio | Dux incluye dock, lanzador, widgets de escritorio, papelera y reglas de ventanas | Dejar fuera de la primera entrega. Evaluar una función concreta cuando la experiencia de consola la necesite. |

## Evidencia de DuxShell

Las rutas siguientes son relativas a `quickshell/` de la copia de DuxShell.

| Página | Archivos de referencia | Controles observados |
| --- | --- | --- |
| Pantallas | `Modules/Settings/DisplayConfigTab.qml`, `DisplayWidgetsTab.qml` | Disposición, perfiles, aplicación y descarte, asignación de pantallas. |
| Energía | `Modules/Settings/PowerSleepTab.qml`, `BatteryTab.qml` | Tiempos por fuente, bloqueo previo, suspensión, límites de carga y avisos. |
| Usuarios y seguridad | `Modules/Settings/UserAccountsTab.qml`, `UsersTab.qml`, `LockScreenTab.qml`, `GreeterTab.qml` | Perfil, administración con polkit, fondo del bloqueo, autenticación y greeter. |
| Fecha y región | `Modules/Settings/TimeWeatherTab.qml`, `LocaleTab.qml` | Formatos de hora y fecha, primer día de semana, idioma. El tiempo meteorológico es opcional. |
| Audio y media | `Modules/Settings/AudioTab.qml`, `SoundsTab.qml`, `MediaPlayerTab.qml` | Entradas y salidas, límites, sonidos, reproductores y letras. |
| OSD y avisos | `Modules/Settings/OSDTab.qml`, `NotificationsTab.qml`, `NotificationRulesTab.qml` | Eventos por tipo, posición, duración, prioridades y reglas. |
| Isla | `Modules/Settings/DBarTab.qml`, `DBarAppearanceTab.qml`, `Modules/DIsland/` | Posición, estilo, visibilidad, superficies y actividades. |
| Interfaz | `Modules/Settings/ThemeSurfacesTab.qml`, `MotionTab.qml`, `AccessibilityTab.qml` | Opacidad, desenfoque condicionado al compositor, movimiento y densidad. |
| Información | `Modules/Settings/AboutTab.qml` | Versiones, runtime, herramientas y capacidades. |

## Diseño de navegación propuesto

Conservar la navegación lateral con búsqueda y el frame de AsterShell.
Agrupar por intención para que cada página se alcance con el mando.

- **Personalización** — Apariencia, superficies, pantalla de bloqueo e Isla.
- **Dispositivo** — Pantallas, energía y batería, hardware.
- **Experiencia** — Audio y multimedia, indicadores en pantalla, notificaciones.
- **Sistema** — Red y Bluetooth, controles, usuarios, seguridad, fecha y región, acerca de.
- **Contenido** — Biblioteca y capturas, con acceso a Dconsole para sus propios ajustes.

Los grupos organizan el menú. La búsqueda debe encontrar cada página y sus
opciones. Al pulsar B se vuelve al lateral o al nivel anterior. El foco lateral
puede previsualizar una página cuando no hay cambios pendientes. La acción A
confirma y el teclado en pantalla conserva la edición segura.

## Arquitectura y orden de trabajo

1. **Inventario de capacidades.** Registrar proveedor, estado, lectura, escritura
   y motivo de indisponibilidad para cada función. Reutilizar UPower, PipeWire,
   MPRIS, NetworkManager y SleepLockService donde ya existen.
2. **Preferencias de la shell.** Consolidar rutas y búsqueda. Crear preferencias
   versionadas para OSD, Isla y notificaciones. Reutilizar controles con foco,
   teclado y tacto. Probar migración y valores predeterminados.
3. **OSD y notificaciones.** Un servicio de eventos alimenta indicadores breves
   y el centro de avisos. Distinguir cambios de usuario de lecturas iniciales.
   No tomar el nombre de servicio de notificaciones de otra shell sin elección
   explícita. No molestar suprime ventanas emergentes y conserva el historial.
4. **Pantallas y energía.** Adaptar el backend al compositor y a logind. Antes de
   cambiar salidas, guardar estado y ofrecer reversión temporizada. Las opciones
   de suspensión, brillo y carga deben mostrar disponibilidad y errores reales.
5. **Sistema y seguridad.** Implementar información de hardware, cuenta actual,
   fecha, región y acerca de. Las operaciones privilegiadas pasan por servicios
   del sistema y confirmación. No manipular PAM ni cuentas automáticamente.
6. **Validación.** Probar servicios ausentes, cambios rechazados, desconexiones,
   pantalla pequeña, movimiento reducido y mando físico. Las pruebas aisladas
   no sustituyen una prueba de suspensión y desbloqueo en la consola.

Los adaptadores de sistema deben mantenerse fuera de los componentes visuales.
Para procesos nuevos, preferir Go y APIs del sistema según la arquitectura
existente. Las operaciones peligrosas requieren confirmación y recuperación.

## Límites de la primera entrega

Quedan fuera los espacios de trabajo, reglas generales del compositor, gestión
completa del dock, plugins de escritorio, impresión, portapapeles avanzado,
servicios meteorológicos y personalización GTK/Qt de aplicaciones externas.
Los ajustes de hardware dependientes del fabricante se incorporarán cuando
exista un proveedor comprobado. Ningún control debe simular una escritura
exitosa cuando el servicio no esté disponible.

## Revisión independiente por recorridos de consola

La selección inicial partió de las áreas indicadas por el propietario y del
catálogo de DuxShell. Para evaluar cobertura de consola se revisaron también
los recorridos siguientes. Son requisitos propuestos y requieren comprobar
el soporte de Dconsole y del sistema antes de ofrecer acciones.

| Recorrido | Necesidad adicional | Responsable y prioridad |
| --- | --- | --- |
| Encender y llegar al juego | Configuración inicial, idioma, conexión opcional, recuperación si un servicio no arranca | Shell para preferencias y diagnóstico; sistema para inicio de sesión. P0. |
| Encontrar y ejecutar juegos | Estado instalado, espacio disponible, rutas desconectadas, errores de lanzamiento, progreso de importación | Dconsole para catálogo y operaciones; shell para presentación. P0. |
| Jugar y volver | Menú rápido durante juego, regreso al juego, confirmar cierre, distinguir juego activo y sesión terminada | Overlay y Dconsole según capacidades verificadas. P0. |
| Suspender y reanudar | Bloqueo seguro, regreso al juego cuando el motor lo permita, cambios de mando y audio tras reanudar | logind, compositor, Dconsole y shell. P0. La suspensión del sistema no garantiza restauración de partidas. |
| Conectar un mando | Detección, batería si existe, prueba de botones, asignación, zona muerta y vibración por dispositivo | Dconsole o proveedor de entrada. P0 para navegación y prueba; P1 para calibración avanzada. |
| Usar la consola con poca batería | Avisos, perfil de energía, carga y límites soportados | UPower, perfiles y proveedor específico del hardware. P0 para estado y avisos; P1 para límites y métricas térmicas. |
| Jugar sin conexión | Biblioteca local utilizable y explicación de funciones en línea no disponibles | Dconsole y servicios de red. P0. No asumir que cada juego admite modo sin conexión. |
| Administrar almacenamiento | Espacio interno y externo, estado de rutas, expulsión segura si procede | Sistema para montaje; Dconsole para ubicación de juegos. P0 para lectura; P1 para mover juegos con verificación. |
| Proteger partidas | Ubicación y estado de guardados, copias y sincronización si hay proveedor | Dconsole o gestor de guardados. P1. No prometer nube o recuperación sin soporte. |
| Actualizar y recuperarse | Versión instalada, resultado de actualización, reversión y vía de recuperación | Actualizador de shell existente; actualizaciones del sistema y firmware pertenecen al sistema. P0 para estado y recuperación. |
| Conectar una pantalla | Modo externo, resolución, escala, audio y retorno si una pantalla falla | Compositor y sistema de audio. P1 con confirmación y reversión temporizada. |
| Usar la interfaz con distintas necesidades | Texto legible, contraste, foco visible, remapeo, movimiento reducido y lectura de interfaz cuando exista proveedor | Shell y servicios de accesibilidad. P0 para legibilidad y navegación; evaluar lector de pantalla como capacidad específica. |
| Resolver un fallo | Estado de servicios, registros locales, exportación voluntaria sin secretos | Shell y Dconsole. P0 para diagnóstico básico. |

P0 significa experiencia básica a validar antes de distribuir. P1 indica una
ampliación condicionada a soporte real. La prioridad es una propuesta de
producto. No certifica que cada función esté implementada.

## Referencias de contraste

- [Guía de uso de Steam Deck](https://help.steampowered.com/en/faqs/view/69E3-14AF-9764-4C28)
  para ejemplos de almacenamiento, entrada y conectividad.
- [Guía de recuperación de SteamOS](https://help.steampowered.com/en/faqs/view/1b71-edf2-eb6d-2bb3)
  para distinguir actualización y recuperación del sistema.
- [Xbox Accessibility Guideline 112](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/112)
  para navegación consistente.
- [Xbox Accessibility Guideline 107](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/107)
  para alternativas de entrada.

Estas referencias sirven como contraste de recorridos. Las capacidades de una
consola comercial no implican que AsterShell disponga de sus proveedores.

## Referencia de mandos

La revisión de Dconsole y el plan específico de entrada están en [Mando y Dconsole](auditoria-mando-dconsole.md).
