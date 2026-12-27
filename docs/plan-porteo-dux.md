> Registro de la migración estructural anterior. Para la adopción arquitectónica de Dux, consulta [el plan correctivo](plan-refactorizacion-dux.md).

# Plan de porteo de V-Shell a la estructura de Dux Shell Starter

## Objetivo y alcance

Reorganizar la shell completa alrededor de una entrada QML pequeña, módulos de pantalla, servicios, componentes propios y la biblioteca compartida DCommon. El resultado debe conservar el inicio editable, la biblioteca, el overlay, el bloqueo, la paleta, los ajustes, la integración con Dconsole y los datos del usuario. La migración se hará en cortes funcionales que puedan ejecutarse y probarse antes de retirar rutas antiguas.

Referencias de estructura y contrato de componentes:

- [Dux Shell Starter](https://github.com/duxlabs-dev/dux-shell-starter/blob/master/README.md)
- [Dux QML Common](https://github.com/duxlabs-dev/dux-qml-common#the-contract)
- [Reglas visuales del proyecto](../AGENTS.md)

## Estructura final propuesta

```text
AsterShell/
├── core/                         # Supervisión Dux e IPC de V-Shell
├── quickshell/
│   ├── shell.qml                  # Composición y ciclo de vida
│   ├── DCommon/                   # Copia vendorizada de un commit fijado
│   ├── Common/                    # Puente con DCommon, tema, rutas y contratos
│   ├── Modules/
│   │   ├── Home/                  # Inicio, páginas, cuadrícula y editor
│   │   ├── Library/               # Plataformas, juegos, ficha y arte
│   │   ├── SystemCenter/          # Ajustes y aplicaciones del sistema
│   │   ├── Island/                # Estado, control rápido y avisos
│   │   ├── Media/                 # Reproductores y controles
│   │   ├── Game/                  # Overlay, captura y sesión
│   │   └── Lock/                  # Vista previa y bloqueo seguro
│   ├── Services/                  # Adaptadores de Dconsole y del sistema
│   ├── Widgets/                   # Componentes exclusivos de V-Shell
│   └── Motion/                    # Transiciones y geometría
├── assets/                       # Arte y recursos propios
├── theme/                        # Generación Matugen y paletas de respaldo
├── dev/                          # Lanzamiento y sesión Niri aislada
├── tests/                        # Contratos, geometría, IPC y pruebas visuales
└── docs/                         # Arquitectura y guías de uso
```

El supervisor Go está en `core/cmd/vshell/`. La entrada de composición está en `quickshell/SessionWindow.qml` y `shell.qml` la instancia. Los tokens de tema viven en `Services/Theme/` y el puente en `Services/dux/`. Los componentes reutilizables permanecen en `Widgets/`, y los archivos JavaScript compartidos en la raíz de `Services/`. Dconsole seguirá siendo el proceso responsable de catálogo, scraper, mando y sesiones de juego. El supervisor solo debe gestionar el ciclo de vida de la interfaz y el IPC propio de V-Shell. No habrá dos autoridades para el catálogo ni para los controles.

## Destino de cada parte actual

| Actual | Destino | Responsabilidad |
| --- | --- | --- |
| `shell.qml` | `quickshell/shell.qml` y `Modules/*` | Entrada breve, ventanas y enrutamiento de pantallas |
| `components/MorphFrame.qml`, `LiquidFrame.qml`, `GlassSurface.qml` | `Widgets/Frame/` | Frame, muescas y superficies propias |
| `components/FocusWallpaper.qml`, `HomeBackdropScrim.qml`, `FocusCorners.qml` | `Modules/Home/` y `Widgets/Focus/` | Fondo reactivo y foco |
| `components/StatusIsland.qml`, `HomeIsland.qml`, `StatusHeader.qml`, `QuickTile.qml` | `Modules/Island/` | Isla compacta y expandida |
| `components/MediaPlayer.qml`, `CompactMediaPlayer.qml`, `TransportControls.qml`, `WaveSeekBar.qml`, `AlbumArt.qml` | `Modules/Media/` y `Widgets/Media/` | Reproducción y vistas reutilizables |
| `components/GameCover.qml`, `LibraryArtwork.qml`, `FoldArtwork.qml`, `ArtworkBackdrop.qml` | `Modules/Library/Artwork/` | Arte proporcional, recorte y collage |
| `components/ElementHost.qml`, `elements/*`, `system/ElementRegistry.js`, `CustomElements.js` | `Modules/Home/Elements/` | Registro, host y widgets editables |
| `menus/HomeShelf.qml`, `GridEditor.qml`, `GamePickerGrid.qml` | `Modules/Home/` | Páginas, selección y editor |
| `menus/LibraryView.qml`, `DetailFrame.qml`, `AssetEditor.qml`, `LibraryManager.qml`, `LibraryModel.js` | `Modules/Library/` | Carrusel de plataformas, lista vertical, ficha y gestión |
| `menus/SystemCenter.qml`, `ShellSettings.qml`, `VShellPage.qml`, `DconsoleSettings.qml`, `AudioPage.qml`, `NetworkPage.qml`, `BatteryPage.qml`, `CalendarPage.qml` | `Modules/SystemCenter/` | Pantallas de configuración y apps |
| `menus/QuickShade.qml`, `MediaPopup.qml` | `Modules/Island/` y `Modules/Media/` | Paneles contextuales |
| `menus/GameOverlayWindow.qml`, `components/SessionOverlay.qml` | `Modules/Game/` | Overlay del juego y acciones |
| `menus/LockPreview.qml`, `system/secure-lock/*`, `components/Lock*.qml` | `Modules/Lock/` | Diseño compartido y autenticación segura |
| `system/DconsoleClient.qml`, `GamepadInput.qml`, `GamepadConfirm.qml`, `GamepadFocus.js` | `Services/Dconsole/` y `Services/Input/` | IPC, foco y mando |
| `system/SystemData.qml`, `AudioService.qml`, `PlayerService.qml`, `MediaSession.qml`, `NetworkControl.qml`, `PowerService.qml`, `NotificationFeed.qml` | `Services/System/` | Estado del sistema y acciones reales |
| `system/Theme.qml`, `Palette.js`, `DesignTokens.js`, `theme/*` | `Common/Theme/` y `theme/` | Roles, Matugen y contrato de DCommon |
| `system/StateStore.qml`, `FramePreferences.qml`, `FrameSettings.js` | `Services/Settings/` | Estado persistente y migraciones de esquema |
| `system/HomeLayout.js`, `GridLayout.js`, `CardLayout.js`, `Viewport.js`, `motion/*` | `Modules/Home/Layout/` y `Motion/` | Distribución, escalado y geometría |
| `system/LibraryCollage.qml`, `render_library_artwork.py`, `generate_library_collage.py` | `Services/Artwork/` | Caché de arte y generación fuera de la escena |
| `system/ShellUpdateMonitor.qml`, `check_shell_release.py`, `install_shell_update.py`, `SleepLockService.qml`, `sleep_lock.py` | `Services/Updates/` y `Services/Lock/` | Actualización y suspensión |

Los componentes básicos de `components/` y los controles de `menus/` se compararán con DCommon. Donde DCommon cubra la interacción y el estilo, se usará su componente. El frame, las esquinas de foco, la isla y los tratamientos del arte seguirán siendo componentes propios por su función e identidad visual.

## Contratos antes de mover pantallas

1. **Tema.** Un adaptador entrega a `DCommon.Common.Style` la paleta activa, tipografía, tamaños, formas, contraste y movimiento reducido. `Theme.qml` sigue siendo la fuente inicial mientras se migra. Verificar AMOLED, oscuro y claro con wallpapers claros y oscuros.
2. **Estado.** Mantener compatibilidad con `StateStore` y sus JSON actuales. Cada cambio de esquema tendrá versión, lectura del formato anterior y prueba de conservación.
3. **Servicios.** Un adaptador por dominio publica propiedades y acciones QML. Dconsole mantiene catálogo, sesiones, scraper y mando. Los servicios locales cubren audio, red, batería, avisos, medios, bloqueo y actualizaciones.
4. **Navegación.** Una sola capa define ruta actual, foco, volver, modal y acción primaria. Los módulos declaran acciones sin manipular directamente ventanas ajenas.
5. **Arte.** Todo `Image` usa ajuste o recorte proporcional. Los controles de tamaño, banner, fondo y escala se mantienen a nivel global y por juego.
6. **Movimiento.** Tokens comunes para duración, curva y desplazamiento. Cada transición ofrece una variante de movimiento reducido.
7. **Procesos.** Dux shellapp ejecuta la UI y expone su IPC local. Conserva el contrato independiente de Dconsole. El protocolo de Dconsole permanece en su adaptador. Bloqueo seguro y actualización se revisan antes de cambiar el ciclo de vida del proceso.

## Orden de ejecución

| Fase | Entrega verificable | Dependencia |
| --- | --- | --- |
| 0. Inventario | Mapa de dependencias, capturas base, datos de prueba y compatibilidad de Quickshell con DCommon | Ninguna |
| 1. Base | DCommon fijado por revisión, puente de tema y control integrado dentro de V-Shell | 0 |
| 2. Servicios y estado | Adaptadores, rutas de datos y migración de preferencias probada | 1 |
| 3. Navegación | Enrutador común, foco, entradas y transiciones con Inicio y Ajustes funcionando | 2 |
| 4. Inicio | Páginas editables, elementos, editor y wallpaper dinámico en la nueva estructura | 3 |
| 5. Biblioteca | Plataformas horizontales grandes, juegos en lista vertical, ficha, arte y scraper | 3 |
| 6. Sistema | Isla, medios, Centro de control, aplicaciones y ajustes completos | 3 |
| 7. Juego y bloqueo | Overlay, sesión, bloqueo PAM y suspensión en la nueva estructura | 3, 5, 6 |
| 8. Supervisor y empaquetado | Supervisor Go, CLI y actualizador adaptado a la nueva ruta | 4 a 7 |
| 9. Retirada | Sustituir imports antiguos, eliminar duplicados y cerrar documentación | 4 a 8 |

Inicio y Biblioteca podrán avanzar en paralelo después del contrato de navegación. La fase 8 usa un supervisor Go propio y pequeño. Permite reiniciar Quickshell y consultar su estado mediante un socket privado por repositorio. La instalación y reversión de versiones siguen a cargo del actualizador Git existente.

## Criterios de cierre por fase

- Cada fase deja un flujo completo utilizable con teclado, mando, ratón y tacto.
- `qmllint-qt6`, pruebas de JS y Python, y pruebas focalizadas de la fase pasan.
- En Niri se revisan 720p, 1080p, una escala aumentada y fondos claros y oscuros.
- Ningún arte cambia su proporción. El texto y los iconos permanecen nítidos.
- Las preferencias, overrides de arte y layouts existentes cargan tras la migración.
- Inicio, juego, overlay y bloqueo conservan sus rutas de entrada y salida.
- Una fase se retira del árbol antiguo solo después de validar su reemplazo.

## Riesgos que se prueban temprano

| Riesgo | Comprobación |
| --- | --- |
| DCommon o su runtime no cargan con el Quickshell instalado | Galería mínima con imports y lint antes del porteo |
| La paleta de DCommon no coincide con Matugen | Contrato de colores y revisión de los tres modos |
| Cambiar rutas rompe QML, assets o el actualizador | Arranque desde la ruta final y pruebas de instalación en copia temporal |
| El estado cambia durante una migración | Copia de datos de prueba y pruebas de ida desde el formato actual |
| El overlay o el bloqueo falla en Niri | Prueba en sesión anidada antes de cambiar el lanzador principal |
| Dos procesos controlan el mismo estado | Mapa de autoridad por dato e IPC documentado |

## Estado y verificación

La estructura está migrada. DCommon se incorpora como copia vendorizada en la revisión
`5ebb9d476fee16d557db1a005c957b05537b210e`, con licencia y procedencia en
`THIRD_PARTY_NOTICES.md`. Se conserva la identidad visual y la paleta de V-Shell.

- `make build` compila el supervisor con la UI embebida. `dev/run-shell.sh` compila el supervisor de desarrollo si falta y ejecuta la UI del repositorio mediante Dux.
- `core/bin/vshell --root "$PWD" status|restart|stop` controla el supervisor desde la raíz del repositorio. `ipc` reenvía argumentos a Quickshell.
- `make test` ejecuta las pruebas de JavaScript, Python y Go. Las pruebas QML de integración se ejecutan con `python3 tests/dconsole_ipc_test.py`, `python3 tests/library_manager_ipc_test.py` y `python3 tests/system_center_smoke.py`.
- Se abrió `dev/run-niri.sh` en un compositor anidado con Dconsole y estado aislados. Se comprobaron Inicio, Biblioteca, V-Shell en Ajustes, apertura y cierre del overlay, y reinicio del supervisor.
- La matriz visual de Inicio, Biblioteca y overlay pasó en Niri virtual a 720p y 1080p con las tres apariencias. Se reproduce con `./dev/visual-check/run.sh`.
- La misma matriz pasó con escala al 140 %. Se reproduce añadiendo `ASTER_VISUAL_SCALE=140`.
- El supervisor con runtime nativo se conectó a Dconsole real y abrió y cerró el overlay en Niri aislado.
- El actualizador comprueba la revisión del runtime Qt nativo. Si cambia, lo recompila y verifica antes de generar el ejecutable. Conserva la biblioteca anterior si falla la compilación.
- Se probaron actualización, recompilación, reinicio y reversión del binario nativo desde QML en una copia Git temporal con Niri aislado.
- El runtime Qt fijado se compiló con dependencias temporales y se ejecutó embebido. La ruta opcional `make build QTRUNTIME=1` requiere las dependencias de desarrollo Qt del runtime.
- El bloqueo Wayland adquirió la sesión de Niri anidada mediante el runtime embebido. La prueba opcional se activa con `ASTER_VISUAL_QUICK=1 ASTER_VISUAL_LOCK_TEST=1`.
- `make real-library-test` verifica el controlador QML con Dconsole real, una ROM temporal, favoritos, ficha y lanzamiento. La red y los dispositivos de entrada quedan aislados. El scraping en línea requiere una prueba con credenciales propias.
- `make quick-test` verifica gestos virtuales y recorte proporcional en portadas horizontales, verticales y cuadradas.
- El recorrido de botones desde el IPC de Dconsole hasta el enrutador QML se verifica con eventos sintéticos en `tests/gamepad_pipeline_smoke.py`.
- Un D-Bus privado simula logind y verifica la entrega del inhibidor, su liberación tras el bloqueo y su readquisición al reanudar. La prueba no suspende el equipo.
- La conversación PAM se probó con políticas temporales de aceptación y rechazo. Quedan pendientes la política de autenticación del usuario, el mando y táctil físicos y la suspensión/reanudación del sistema. Requieren dispositivos o interacción del usuario.

Las rutas de la tabla describen el destino por responsabilidad. La ubicación exacta se puede consultar en el árbol actual de `quickshell/`.
