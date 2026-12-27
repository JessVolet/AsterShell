# Mapa de porteo Dux

Inventario del código propio. Las referencias se obtienen por nombre y pueden incluir coincidencias indirectas. Los componentes cargados por registro o URL requieren revisión específica. DCommon se mantiene vendorizado en `quickshell/DCommon` y su revisión se fija en `THIRD_PARTY_NOTICES.md`.

Se comparó [DuxShellStarter](https://github.com/duxlabs-dev/dux-shell-starter)
en `4dee51cd3d94d5c3ab58b9410bd950fe07ce1d59`. Su contrato de ciclo de vida
se implementa con `dux-go/shellapp` y su IPC. La interfaz Aster conserva su
composición a pantalla completa. Dconsole mantiene la autoridad del catálogo,
las sesiones y el mando. DCommon se mantiene vendorizado en una revisión
posterior a la del starter, fijada en `THIRD_PARTY_NOTICES.md`.

## Contratos de estado y pruebas

- Inicio y widgets usan `StateStore.layoutJson`. Las pruebas de modelos están en `tests/home-layout.test.cjs` y `tests/layout.test.cjs`.
- Biblioteca y arte usan el catálogo de Dconsole y `libraryAssetsJson` / `libraryDefaultsJson`. Véanse las pruebas `library-xmb`, `library_manager_ipc` y `render_library_artwork`.
- Sistema, tema y entrada usan servicios inyectados. Véanse `tests/system_center_smoke.py`, `tests/navigation_smoke.py` y `tests/dux_theme_smoke.py`.
- Bloqueo y actualizaciones tienen pruebas Python específicas. La autenticación y las acciones reales requieren validación en sesión aislada.

## Contratos extraídos en la migración

- `HomeSurface` compone Inicio y su panel de edición. `StatusSurface` agrupa la isla y sus controles. `ShellPanels` conecta las vistas de Biblioteca, sistema, medios y bloqueo con el coordinador de la ventana.

- `ShellKeyboardRouter` decide los atajos globales y respeta las superficies modales.
- `HomeNavigation` controla páginas, foco y desplazamiento. `HomeEditController` gestiona arrastre, redimensionado y vista previa sobre el modelo de Inicio.
- `LibraryController` coordina selección, navegación y acciones de Dconsole. `LibraryBrowserLists` adapta las listas DCommon al carrusel horizontal y la lista vertical.
- `NotesPanel` ofrece una pantalla propia con teclado de mando. `CalendarPage` usa DMonthGrid y `LabeledField` usa DTextField cuando no se requieren entradas sensibles.
- Pruebas de contratos en `make smoke`. Las superficies de arte conservan recorte proporcional y composición propia.

## Servicios extraídos

- `DuxBindings` concentra las conexiones de tema, preferencias, idioma y registro de DCommon.
- `GameLayerHost` administra la ventana Wayland del overlay y expone sus acciones a la composición principal.
- El router de teclado devuelve la ficha de Biblioteca a su lista antes de cerrar la pantalla, igual que el mando.

`PaletteController` ejecuta la generación de paleta y serializa cambios de modo.
`GameCapture` coordina la captura mediante Dconsole y la ventana activa de Niri aislado.
Ambos reciben sus dependencias desde la composición de la shell.

## Inventario

Las fichas de [evidencia](dux-port-evidence.json) añaden dependencias y consumidores
nominales, claves persistentes referenciadas directamente y pruebas de flujo.
Las referencias dinámicas y el estado inyectado requieren revisión del contrato.
Regenera las fichas con `python3 dev/port-evidence.py --write` desde la raíz
del proyecto. Usa `--check` para detectar diferencias y `--file RUTA` para
consultar una ficha.

| Archivo bajo quickshell | Responsabilidad | Decisión | Referencias nominales |
| --- | --- | --- | --- |
| `Common/ShellKeyboardRouter.qml` | Atajos y prioridad del teclado | Extraer | `SessionWindow.qml` |
| `Common/ActionRouter.qml` | Despacho de acciones de Inicio y ajustes | Extraer | `SessionWindow.qml` |
| `Common/PanelNavigation.qml` | Estado y animación de paneles | Extraer | `SessionWindow.qml` |
| `Examples/CustomClock.qml` | Ejemplo de widget personalizado | Conservar | `Services/CustomElements.js` |
| `Services/System/GameCapture.qml` | Captura de juego y respuesta IPC | Extraer | `SessionWindow.qml` |
| `Services/Theme/PaletteController.qml` | Generación y cola de paleta | Extraer | `SessionWindow.qml` |
| `Modules/SystemCenter/NotesPanel.qml` | Notas y teclado virtual | Sustituir detalle genérico | `SessionWindow.qml` |
| `Modules/Library/LibraryController.qml` | Selección y acciones de Biblioteca | Extraer | `Modules/Library/LibraryView.qml` |
| `Modules/Library/LibraryBrowserLists.qml` | Carrusel y lista con controles DCommon | Adaptar a DCommon | `Modules/Library/LibraryView.qml` |
| `Modules/Home/HomeEditController.qml` | Arrastre, tamaño y vista previa | Extraer | `SessionWindow.qml` |
| `Modules/Home/HomeNavigation.qml` | Páginas, foco y desplazamiento de Inicio | Extraer | `SessionWindow.qml` |
| `Modules/Game/GameOverlayWindow.qml` | Superficie de overlay de juego | Conservar flujo / migración incremental | `SessionWindow.qml` |
| `Modules/Home/Elements/BatteryElement.qml` | Widget de batería | Conservar flujo / migración incremental | `Services/ElementRegistry.js` |
| `Modules/Home/Elements/CalendarElement.qml` | Widget de calendario | Conservar flujo / migración incremental | `Services/ElementRegistry.js` |
| `Modules/Home/Elements/ClockElement.qml` | Widget de reloj | Conservar flujo / migración incremental | `Services/ElementRegistry.js` |
| `Modules/Home/Elements/ElementContent.qml` | Selección del contenido del widget | Conservar flujo / migración incremental | `Examples/CustomClock.qml`, `Modules/Home/Elements/GameElement.qml`, `Modules/Home/Elements/IconElement.qml` y 3 más |
| `Modules/Home/Elements/FriendsElement.qml` | Widget de amigos | Conservar flujo / migración incremental | `Services/ElementRegistry.js` |
| `Modules/Home/Elements/GameElement.qml` | Widget de juego | Conservar flujo / migración incremental | `Services/ElementRegistry.js` |
| `Modules/Home/Elements/IconElement.qml` | Acceso a aplicaciones | Conservar flujo / migración incremental | `Services/ElementRegistry.js` |
| `Modules/Home/Elements/InfoCard.qml` | Tarjeta informativa | Conservar flujo / migración incremental | `Modules/Home/Elements/BatteryElement.qml`, `Modules/Home/Elements/CalendarElement.qml`, `Modules/Home/Elements/ClockElement.qml` y 3 más |
| `Modules/Home/Elements/MediaElement.qml` | Widget de reproducción | Conservar flujo / migración incremental | `Services/ElementRegistry.js` |
| `Modules/Home/Elements/MissingElement.qml` | Widget de tipo desconocido | Conservar flujo / migración incremental | `SessionWindow.qml` |
| `Modules/Home/Elements/PhotosElement.qml` | Widget de fotos | Conservar flujo / migración incremental | `Services/ElementRegistry.js` |
| `Modules/Home/GamePickerGrid.qml` | Selección de juegos | Conservar flujo / migración incremental | `Modules/Home/HomeShelf.qml` |
| `Modules/Home/GridEditor.qml` | Edición de posiciones y propiedades | Conservar flujo / migración incremental | `SessionWindow.qml` |
| `Modules/Home/HomeBoard.qml` | Representación y gestos de la cuadrícula | Extraer | `SessionWindow.qml` |
| `Modules/Home/HomeController.qml` | Persistencia y operaciones de la cuadrícula | Extraer | `SessionWindow.qml` |
| `Modules/Home/HomeShelf.qml` | Selector de elementos para Inicio | Conservar flujo / migración incremental | `SessionWindow.qml` |
| `Modules/Island/QuickShade.qml` | Centro rápido de estado y notificaciones | Conservar flujo / migración incremental | `SessionWindow.qml` |
| `Modules/Library/AssetEditor.qml` | Edición de portada, banner y fondo | Conservar flujo / migración incremental | `Modules/Library/LibraryView.qml`, `SessionWindow.qml` |
| `Modules/Library/LibraryCanvas.js` | Geometría de ficha y vista previa | Conservar presentación propia | `Modules/Library/LibraryView.qml` |
| `Modules/Library/LibraryManager.qml` | Alta de bibliotecas y solicitudes de scraping | Conservar flujo / migración incremental | `SessionWindow.qml` |
| `Modules/Library/LibraryModel.js` | Normalización del catálogo y preferencias de arte | Conservar flujo / migración incremental | `Modules/Home/Elements/GameElement.qml`, `Modules/Home/GamePickerGrid.qml`, `Modules/Home/HomeShelf.qml` y 3 más |
| `Modules/Library/LibraryView.qml` | Composición de Biblioteca y entrada | Adaptar a controlador y listas DCommon | `SessionWindow.qml` |
| `Modules/Lock/LockPreview.qml` | Vista previa del bloqueo | Conservar flujo / migración incremental | `SessionWindow.qml` |
| `Modules/Media/MediaPopup.qml` | Página del reproductor | Conservar flujo / migración incremental | `SessionWindow.qml` |
| `Modules/SystemCenter/AudioPage.qml` | Dispositivos y niveles de audio | Conservar flujo / migración incremental | `Modules/SystemCenter/SystemCenter.qml` |
| `Modules/SystemCenter/BatteryPage.qml` | Energía y perfiles | Conservar flujo / migración incremental | `Modules/Island/QuickShade.qml`, `Modules/SystemCenter/SystemCenter.qml` |
| `Modules/SystemCenter/CalendarPage.qml` | Calendario con DMonthGrid | Adaptar a DCommon | `Modules/Island/QuickShade.qml` |
| `Modules/SystemCenter/ControllerKeyboard.qml` | Entrada de texto con mando | Conservar flujo / migración incremental | `Modules/SystemCenter/SystemCenter.qml` |
| `Modules/SystemCenter/DconsoleHooks.qml` | Estado, ejecución y cancelación de tareas de Dconsole | Adaptar al contrato IPC sin exponer comandos | `Modules/SystemCenter/SystemCenter.qml` |
| `Modules/SystemCenter/DconsoleSettings.qml` | Configuración del daemon | Conservar flujo / migración incremental | `Modules/SystemCenter/SystemCenter.qml` |
| `Modules/SystemCenter/FrameEditor.qml` | Preferencias del frame | Conservar flujo / migración incremental | `SessionWindow.qml` |
| `Modules/SystemCenter/LabeledField.qml` | Campo de texto etiquetado | Adaptar a DTextField y conservar entrada sensible | `Modules/Home/GridEditor.qml`, `Modules/Library/AssetEditor.qml`, `Modules/Library/LibraryManager.qml` |
| `Modules/SystemCenter/NetworkPage.qml` | Conexiones de red | Conservar flujo / migración incremental | `Modules/SystemCenter/SystemCenter.qml` |
| `Modules/SystemCenter/NumberControl.qml` | Ajuste numérico | Conservar flujo / migración incremental | `Modules/Home/GridEditor.qml`, `Modules/Library/AssetEditor.qml`, `Modules/SystemCenter/ShellSettings.qml` |
| `Modules/SystemCenter/SessionHistory.qml` | Historial de sesiones | Conservar flujo / migración incremental | `SessionWindow.qml` |
| `Modules/SystemCenter/SettingAction.qml` | Adaptador de SettingsRow de DCommon | Adaptar a DCommon | `Modules/SystemCenter/AudioPage.qml`, `Modules/SystemCenter/ShellSettings.qml`, `Modules/SystemCenter/SystemCenter.qml` y 1 más |
| `Modules/SystemCenter/ShellSettings.qml` | Preferencias de la shell | Conservar flujo / migración incremental | `Modules/SystemCenter/SystemCenter.qml` |
| `Modules/SystemCenter/SystemCenter.qml` | Navegación y composición de ajustes | Conservar flujo / migración incremental | `Modules/Home/GridEditor.qml`, `Modules/Island/QuickShade.qml`, `Modules/Library/AssetEditor.qml` y 2 más |
| `Modules/SystemCenter/VShellPage.qml` | Información y actualizaciones | Conservar flujo / migración incremental | `Modules/SystemCenter/SystemCenter.qml` |
| `Modules/SystemCenter/VaultPage.qml` | Gestión del almacén de Dconsole | Conservar flujo / migración incremental | `Modules/SystemCenter/SystemCenter.qml` |
| `Motion/ContainerGeometry.js` | Geometría de contenedores | Conservar | `Widgets/MorphFrame.qml` |
| `Motion/FrameGeometry.js` | Geometría del marco | Conservar | `Widgets/HomeIsland.qml`, `Widgets/LiquidFrame.qml`, `Widgets/StatusIsland.qml` |
| `Services/Artwork/LibraryCollage.qml` | Caché del collage de portadas | Conservar lógica / adaptar límites | `SessionWindow.qml` |
| `Services/CardLayout.js` | Geometría de tarjetas | Conservar lógica / adaptar límites | `Modules/Home/Elements/IconElement.qml`, `Modules/Home/Elements/InfoCard.qml` |
| `Services/CustomElements.js` | Definiciones de elementos personalizados | Conservar lógica / adaptar límites | `Examples/CustomClock.qml`, `Services/System/SystemData.qml` |
| `Services/Dconsole/DconsoleClient.qml` | Cliente IPC del catálogo y acciones de Dconsole | Conservar lógica / adaptar límites | `SessionWindow.qml` |
| `Services/DesignTokens.js` | Escalas visuales y curvas compartidas | Conservar lógica / adaptar límites | `Modules/Home/Elements/ElementContent.qml`, `Services/Theme/Theme.qml`, `Widgets/IconAction.qml` y 2 más |
| `Services/ElementRegistry.js` | Registro de tipos de widget | Conservar lógica / adaptar límites | `Services/System/SystemData.qml`, `SessionWindow.qml` |
| `Services/FrameSettings.js` | Validación de preferencias del frame | Conservar lógica / adaptar límites | `Modules/SystemCenter/FrameEditor.qml`, `Services/Settings/FramePreferences.qml` |
| `Services/GamepadFocus.js` | Búsqueda y activación de objetivos de foco | Conservar lógica / adaptar límites | `Modules/Library/AssetEditor.qml`, `Modules/Library/LibraryManager.qml`, `Modules/SystemCenter/SystemCenter.qml` y 2 más |
| `Services/GridLayout.js` | Validación y movimiento de celdas | Conservar lógica / adaptar límites | `Modules/Home/HomeController.qml`, `Services/HomeLayout.js`, `SessionWindow.qml` |
| `Services/HomeLayout.js` | Páginas y lienzo de Inicio | Conservar lógica / adaptar límites | `Modules/Home/HomeController.qml`, `SessionWindow.qml` |
| `Services/Input/GamepadInput.qml` | Entrada de mando y conexión al backend | Conservar lógica / adaptar límites | `SessionWindow.qml` |
| `Services/Input/GamepadRouter.qml` | Prioridad de entrada del mando según la superficie | Extraer | `SessionWindow.qml` |
| `Services/Lock/SleepLockService.qml` | Coordinación de bloqueo y suspensión | Conservar lógica / adaptar límites | `SessionWindow.qml` |
| `Services/NavigationMotion.js` | Tiempos y desplazamientos de transición | Conservar lógica / adaptar límites | `Modules/Library/AssetEditor.qml`, `Modules/Library/LibraryManager.qml`, `Modules/Library/LibraryView.qml` y 2 más |
| `Services/Palette.js` | Paletas de reserva y semillas | Conservar lógica / adaptar límites | `Services/Settings/StateStore.qml`, `Services/Theme/Theme.qml` |
| `Services/Settings/FramePreferences.qml` | Preferencias del frame | Conservar lógica / adaptar límites | `SessionWindow.qml` |
| `Services/Settings/StateStore.qml` | Lectura y persistencia de preferencias | Conservar lógica / adaptar límites | `SessionWindow.qml` |
| `Services/ShellInfo.js` | Metadatos de versión | Conservar lógica / adaptar límites | `Modules/SystemCenter/VShellPage.qml`, `Services/Updates/ShellUpdateMonitor.qml` |
| `Services/System/AudioService.qml` | Estado y acciones de audio | Conservar lógica / adaptar límites | `Services/System/SystemData.qml` |
| `Services/System/MediaSession.qml` | Estado y acciones de reproducción | Conservar lógica / adaptar límites | `Modules/Home/Elements/MediaElement.qml`, `Modules/Lock/LockPreview.qml`, `Modules/Media/MediaPopup.qml` y 1 más |
| `Services/System/NetworkControl.qml` | Estado y acciones de red | Conservar lógica / adaptar límites | `Modules/Lock/LockPreview.qml`, `Modules/SystemCenter/NetworkPage.qml` |
| `Services/System/NotificationFeed.qml` | Fuente de notificaciones | Conservar lógica / adaptar límites | `SessionWindow.qml` |
| `Services/System/PlayerService.qml` | Adaptación del reproductor del sistema | Conservar lógica / adaptar límites | `Services/System/SystemData.qml` |
| `Services/System/PowerService.qml` | Estado y perfiles de energía | Conservar lógica / adaptar límites | `Services/System/SystemData.qml` |
| `Services/System/SystemData.qml` | Agregación de servicios del sistema | Conservar lógica / adaptar límites | `SessionWindow.qml` |
| `Services/Theme/Theme.qml` | Paleta activa y superficies semánticas | Conservar lógica / adaptar límites | `SessionWindow.qml` |
| `Services/Updates/ShellUpdateMonitor.qml` | Estado de consultas de actualización | Conservar lógica / adaptar límites | `SessionWindow.qml` |
| `Services/Viewport.js` | Cálculo de escala del área lógica | Conservar lógica / adaptar límites | `Modules/Game/GameOverlayWindow.qml`, `SessionWindow.qml` |
| `Services/check_shell_release.py` | Consulta de versiones publicadas | Conservar lógica / adaptar límites | `Services/Updates/ShellUpdateMonitor.qml` |
| `Services/dux/DuxIntegration.qml` | Idioma y registro para DCommon | Adaptar a DCommon | `SessionWindow.qml` |
| `Services/dux/DuxThemeBridge.qml` | Adaptación de roles de color y movimiento para DCommon | Conservar lógica / adaptar límites | `SessionWindow.qml` |
| `Services/gamepad_a.py` | Ayuda de entrada del mando | Conservar lógica / adaptar límites | `Services/gamepad_navigation.py` |
| `Services/gamepad_navigation.py` | Ayuda de navegación del mando | Conservar lógica / adaptar límites | `Services/Input/GamepadInput.qml` |
| `Services/generate_library_collage.py` | Generación del collage a partir del catálogo | Conservar lógica / adaptar límites | `Services/Artwork/LibraryCollage.qml` |
| `Services/install_shell_update.py` | Instalación y recuperación de actualizaciones | Conservar lógica / adaptar límites | `Services/Updates/ShellUpdateMonitor.qml` |
| `Services/render_library_artwork.py` | Procesamiento proporcional de imágenes | Conservar lógica / adaptar límites | `Widgets/LibraryArtwork.qml` |
| `Services/secure-lock/LockFace.qml` | Interfaz de bloqueo seguro | Conservar lógica / adaptar límites | `Services/secure-lock/shell.qml` |
| `Services/secure-lock/shell.qml` | Entrada independiente del bloqueo seguro | Conservar lógica / adaptar límites | `Common/ActionRouter.qml`, `Modules/Home/Elements/IconElement.qml`, `Modules/Home/HomeController.qml` y 16 más |
| `Services/sleep_lock.py` | Integración de bloqueo con el sistema | Conservar lógica / adaptar límites | `Services/Lock/SleepLockService.qml` |
| `SessionWindow.qml` | Composición de superficies y conexión de servicios | Conservar | `shell.qml` |
| `Widgets/ActionChip.qml` | Adaptador de DButton de DCommon | Adaptar a DCommon | `Modules/Home/GridEditor.qml`, `Modules/Home/HomeShelf.qml`, `Modules/Island/QuickShade.qml` y 15 más |
| `Widgets/AlbumArt.qml` | Portada de álbum | Conservar identidad / revisar contrato | `Widgets/CompactMediaPlayer.qml`, `Widgets/MediaPlayer.qml` |
| `Widgets/ArtworkBackdrop.qml` | Fondo de arte | Conservar identidad / revisar contrato | `Widgets/CompactMediaPlayer.qml`, `Widgets/MediaPlayer.qml` |
| `Widgets/CompactMediaPlayer.qml` | Reproductor compacto | Conservar identidad / revisar contrato | `Modules/Home/Elements/MediaElement.qml`, `Modules/Lock/LockPreview.qml`, `Widgets/HomeIsland.qml` |
| `Widgets/ElementHost.qml` | Contenedor de widgets y gestos de edición | Conservar identidad / revisar contrato | `Modules/Home/HomeBoard.qml` |
| `Widgets/FocusCorners.qml` | Indicador visual de foco | Conservar identidad / revisar contrato | `Widgets/ElementHost.qml` |
| `Widgets/FocusWallpaper.qml` | Transición del fondo al cambiar el foco | Conservar identidad / revisar contrato | `SessionWindow.qml` |
| `Widgets/FoldArtwork.qml` | Ilustración de geometría plegada | Conservar identidad / revisar contrato | `Modules/Home/Elements/IconElement.qml` |
| `Widgets/GameCover.qml` | Presentación de portada | Conservar identidad / revisar contrato | `Modules/Home/Elements/GameElement.qml` |
| `Widgets/GlassSurface.qml` | Superficie translúcida | Conservar identidad / revisar contrato | `Widgets/StatusIsland.qml` |
| `Widgets/Glyph.qml` | Iconografía de la shell | Conservar identidad / revisar contrato | `Modules/Home/Elements/GameElement.qml`, `Modules/Home/Elements/IconElement.qml`, `Modules/Home/Elements/InfoCard.qml` y 16 más |
| `Widgets/HomeIsland.qml` | Acceso de medios desde la isla | Conservar identidad / revisar contrato | `SessionWindow.qml` |
| `Widgets/IconAction.qml` | Acción con icono | Conservar identidad / revisar contrato | `SessionWindow.qml` |
| `Widgets/IconPaths.js` | Trazados de iconos | Conservar identidad / revisar contrato | `Widgets/Glyph.qml` |
| `Widgets/LibraryArtwork.qml` | Presentación de arte | Conservar identidad / revisar contrato | `Modules/Home/Elements/IconElement.qml` |
| `Widgets/LiquidFrame.qml` | Geometría visual del frame | Conservar identidad / revisar contrato | `SessionWindow.qml` |
| `Widgets/LockIslandSurface.qml` | Superficie de isla del bloqueo | Conservar identidad / revisar contrato | `Modules/Lock/LockPreview.qml` |
| `Widgets/LockNotifications.qml` | Avisos del bloqueo | Conservar identidad / revisar contrato | `Modules/Lock/LockPreview.qml` |
| `Widgets/LockQuickPanel.qml` | Controles rápidos del bloqueo | Conservar identidad / revisar contrato | `Modules/Lock/LockPreview.qml` |
| `Widgets/MediaButton.qml` | Botón de medios | Conservar identidad / revisar contrato | `Widgets/MediaPlayer.qml`, `Widgets/TransportControls.qml` |
| `Widgets/MediaIcon.qml` | Iconos de medios | Conservar identidad / revisar contrato | `Widgets/MediaButton.qml` |
| `Widgets/MediaPlayer.qml` | Presentación de reproducción | Conservar identidad / revisar contrato | `Modules/Home/Elements/MediaElement.qml`, `Modules/Lock/LockPreview.qml`, `Modules/Media/MediaPopup.qml` |
| `Widgets/MorphFrame.qml` | Transición de geometría del frame | Conservar identidad / revisar contrato | `Modules/SystemCenter/NotesPanel.qml`, `Modules/Island/QuickShade.qml` |
| `Widgets/QuickTile.qml` | Acceso rápido | Conservar identidad / revisar contrato | `Modules/Island/QuickShade.qml`, `Widgets/LockQuickPanel.qml` |
| `Widgets/SessionOverlay.qml` | Controles rápidos de la sesión de juego | Conservar identidad / revisar contrato | `Modules/Game/GameOverlayWindow.qml`, `SessionWindow.qml` |
| `Widgets/ShellHeader.qml` | Marca y navegación principal | Extraer | `SessionWindow.qml` |
| `Widgets/StatusHeader.qml` | Cabecera de estado | Conservar identidad / revisar contrato | `SessionWindow.qml` |
| `Widgets/StatusIsland.qml` | Estado compacto y expandido | Conservar identidad / revisar contrato | `SessionWindow.qml` |
| `Widgets/TouchSlider.qml` | Adaptador de DSlider a valores de 0 a 1 | Adaptar a DCommon | `Modules/Island/QuickShade.qml`, `Modules/SystemCenter/AudioPage.qml`, `Modules/SystemCenter/FrameEditor.qml` y 3 más |
| `Widgets/TransportControls.qml` | Controles de reproducción | Conservar identidad / revisar contrato | `Widgets/CompactMediaPlayer.qml`, `Widgets/MediaPlayer.qml` |
| `Widgets/UnlockControl.qml` | Interacción de desbloqueo | Conservar identidad / revisar contrato | `Modules/Lock/LockPreview.qml` |
| `Widgets/VShellMark.qml` | Marca visual | Conservar identidad / revisar contrato | `Modules/SystemCenter/VShellPage.qml` |
| `Widgets/WaveSeekBar.qml` | Barra de posición de audio | Conservar identidad / revisar contrato | `Widgets/MediaPlayer.qml` |
| `shell.qml` | Entrada de Quickshell y ventana principal | Conservar | `Common/ActionRouter.qml`, `Modules/Home/Elements/IconElement.qml`, `Modules/Home/HomeController.qml` y 16 más |

El encabezado de navegación se extrae en `Widgets/ShellHeader.qml` y emite destinos al compositor.

## Comparación con el starter

| Starter | Adaptación en AsterShell |
| --- | --- |
| `core/` y comandos de shellapp | `core/` usa shellapp real para ejecutar, reiniciar y detener la UI. |
| `Services/dux/Backend.qml` | `Services/dux/Backend.qml` conecta el IPC Dux y muestra el estado del supervisor. El adaptador de Dconsole conserva su protocolo. |
| Barra por pantalla | `SessionWindow` y módulos de Inicio, Biblioteca y sistema conservan la composición de consola. |
| DCommon como submódulo | Copia fijada y verificada contra upstream, con puente al tema Aster. |
| UI embebida y runtime opcional | `make build` embebe QML. `QTRUNTIME=1` construye el runtime fijado con sus dependencias nativas. |
| Unidad de usuario systemd | `make install` instala la unidad sin activarla. |
| Estado de Quickshell | Identidad estable `aster-shell`, con migración del estado anterior asociado a la ruta QML. |

## Controles DCommon adoptados

| API | Adaptación | Contrato verificado |
| --- | --- | --- |
| `Widgets.DButton` | `Widgets/ActionChip.qml` enlaza texto, icono, variante y clic | Acción de teclado, puntero y activación de mando |
| `Widgets.DSlider` | `Widgets/TouchSlider.qml` convierte 0–100 a 0–1 y conserva el arrastre | Ajuste de volumen y preferencias |
| `Widgets.DTextField` | `Modules/SystemCenter/LabeledField.qml` usa entrada nativa para campos con hints o secretos | Edición y conservación de opciones del teclado |
| `Settings.SettingsRow` | `Modules/SystemCenter/SettingAction.qml` traduce clic a acción de la página | Navegación de ajustes |
| `Widgets.DHorizontalList`, `Widgets.DListView` | `Modules/Library/LibraryBrowserLists.qml` conecta selección al controlador | Plataformas horizontales y juegos verticales |
| `Widgets.DMonthGrid` | `Modules/SystemCenter/CalendarPage.qml` conecta selección y cambio de mes | Calendario del sistema |

La paleta se resuelve mediante `Services/dux/DuxThemeBridge.qml`. La galería
`dev/run-dux-gallery.sh` permite inspeccionar los controles compartidos.
Las pruebas de ejecución QML verifican los contratos en el runtime real.

## Fichas adicionales

| Archivo | Decisión y responsabilidad | Consumidores y estado | Verificación |
| --- | --- | --- | --- |
| `Modules/ShellPanels.qml` | Extraer la composición de superficies | Ventana principal, rutas y preferencias inyectadas | Matriz visual y `system_center_smoke.py` |
| `Modules/Home/HomeSurface.qml` | Conservar la presentación propia de Inicio | Ventana principal, estado de páginas y widgets | `home_controller_smoke.py`, matriz visual |
| `Modules/Island/StatusSurface.qml` | Extraer isla y panel rápido | Ventana principal, adaptadores del sistema | Matriz visual de estado |
| `Modules/Game/GameLayerHost.qml` | Extraer el ciclo de vida de la ventana Wayland | Ventana principal, señales de cierre y captura | Matriz visual de overlay |
| `Services/secure-lock/LockAuthenticator.qml` | Adaptar autenticación al proceso de bloqueo | Pantalla segura, credenciales transitorias | `pam_integration.py` |
| `Services/secure-lock/ControllerKeyboard.qml` | Reutilizar teclado de mando en bloqueo | Pantalla segura, texto transitorio | `tests/quick/tst_lock_keyboard.qml` |
| `Services/secure-lock/GamepadInput.qml` | Reutilizar entrada de mando en bloqueo | Cliente IPC de entrada | `lock_gamepad_integration.py` |
| `Services/secure-lock/LockInputClient.qml` | Adaptar eventos de mando al bloqueo | Pantalla segura, socket Dconsole de solo lectura | `lock_gamepad_integration.py` |
| `Services/dux/DuxBindings.qml` | Centralizar enlaces de DCommon | Ventana principal, tema y preferencias | `dux_theme_smoke.py`, matriz visual |
| `Services/System/StatePanelClient.qml` | Adaptar estados simulados en modo explícito | Servicios del sistema, instantánea local en memoria | `state_panel_smoke.py` |

## Retirada de componentes sin consumidores

Se retiraron el dock y sus ajustes porque Inicio no usa dock. Se conserva el campo histórico `dockJson` al leer y guardar preferencias para evitar perder datos al volver a una versión anterior. También se retiraron el fondo de cabecera, el texto móvil y el confirmador antiguo, que carecían de consumidores. La navegación del mando sigue usando `gamepad_navigation.py`.
