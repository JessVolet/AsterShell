# Auditoría de la dirección de experiencia

Inspección estática del árbol local. Estado al 27 de diciembre de 2026. No se hizo una medición de fotogramas, batería o háptica en la RP5 para esta auditoría. `Parcial` significa que existe una pieza funcional, pero falta el contrato descrito por el documento. `Pendiente` significa que no se encontró implementación propia en el árbol inspeccionado. Los cambios de trabajo preexistentes no se atribuyen a esta auditoría.

## Avance de implementación

La fase de controles añadió `AsterSegmentedControl`, `AsterColorSwatch`, `AsterHeroPreview` y `AsterSlider`. Apariencia usa segmentos, muestras y vista previa del fondo. Audio usa el deslizador con botones de ajuste. Las pruebas Qt de selección y activación de muestras, las pruebas Node y el lint de estos controles pasaron. La vista previa conserva la proporción del fondo. Queda pendiente comprobar visualmente la navegación y los tamaños en RP5.

Se añadieron perfiles de resorte en `DesignTokens.js`, un indicador móvil de foco para Inicio en `MovingFocus.qml` y un interruptor reutilizable en `AsterSwitch.qml`, integrado en dos opciones de Ajustes. `WaveSeekBar.qml` anima la onda durante la reproducción y la aplana al arrastrar o pausar. `AlbumArt.qml` incorpora rotación y cambio de contorno. Ambos respetan la preferencia de movimiento reducido del tema.

Las pruebas Node existentes y la revisión sintáctica QML se ejecutaron localmente. Queda pendiente validar el comportamiento visual y de entrada en Niri y RP5. El foco móvil cubre Inicio; la migración de otras pantallas, los controles restantes, la háptica, AquaSimu y la captura de audio siguen abiertos según el plan.

La fase de entrada incorpora L1/R1 para páginas de Inicio y plataformas o pestañas de Biblioteca. El foco de Inicio se oculta al tocar y vuelve al usar el mando o teclado. El cambio de página usa resortes compartidos. Se añadió una alternativa JavaScript al cálculo de DCommon cuando Quickshell carece de las funciones nativas de resortes. Las pruebas Qt de los botones, Go y Node pasaron. El arranque sin pantalla se mantuvo activo sin errores QML de escena después de corregir esa dependencia. La prueba física y las transiciones entre isla y reproductor siguen pendientes.

## Mapa actual

- Arranque y composición en `quickshell/shell.qml`, `SessionWindow.qml` y `Modules/ShellPanels.qml`.
- Tema en `Services/Theme/Theme.qml`, `Services/Theme/PaletteController.qml`, `Services/DesignTokens.js` y el puente `Services/dux/`. Ya hay roles de color y modos AMOLED, oscuro y claro.
- Pantallas en `Modules/Home/`, `Library/`, `Island/`, `SystemCenter/`, `Media/`, `Lock/` y `Game/`. Controles propios en `Widgets/`. Servicios de sistema, mando y Dconsole en `Services/`.
- DCommon incluye `SpringMotion.qml`, `PressBounce.qml` y controles de ajustes. Su presencia como biblioteca no prueba que las pantallas propias los consuman.
- Biblioteca dibujada principalmente en un Canvas en `Modules/Library/LibraryView.qml` y `LibraryCanvas.js`. La presentación de arte y sus hitboxes viven allí.

## 01 Filosofía y pilares UX

| Requisito | Estado | Evidencia y brecha |
| --- | --- | --- |
| Tema, capas, wallpaper y estado contextual | Parcial | `Theme.qml`, `FocusWallpaper.qml`, `HomeIsland.qml`, `StatusIsland.qml`, `LiquidFrame.qml`. Falta AquaSimu y comprobar profundidad/contraste en RP5. |
| Mando, tacto, ratón y teclado | Parcial | `Input/GamepadRouter.qml`, `GamepadInput.qml`, `Common/ShellKeyboardRouter.qml` y áreas táctiles en pantallas. Falta contrato unificado del último dispositivo, foco fantasma y cobertura completa del mando RP5. |
| Acciones contextuales L1/R1, A/B/X/Y y zona mínima 48 dp | Parcial | El router resuelve A/B/X/Y y cruceta por contexto. No se encontró asignación general L1/R1 ni auditoría de todas las zonas táctiles a 48 dp. |
| 60 fps y bajo consumo | Sin verificar | Hay opción `reduceMotion`, pero faltan perfiles de tiempos de cuadro y consumo en RP5. |

## 02 Movimiento y física

| Requisito | Estado | Evidencia y brecha |
| --- | --- | --- |
| Dos familias de resortes compartidas | Parcial | `DesignTokens.js` define curvas `spatial` y `effects`; DCommon trae `SpringMotion.qml`. `NavigationMotion.js` y varias pantallas aún usan duraciones, `NumberAnimation` y `Easing.OutCubic` propios. |
| Foco flotante global con inercia | Pendiente | `FocusCorners.qml`, `GamepadFocus.js` y la selección de Biblioteca dibujan foco por componente. No se encontró un indicador único que recorra coordenadas y tamaños entre pantallas. |
| Transformación píldora a panel y tarjeta a pantalla | Parcial | Hay transiciones de panel y animación de isla en `LockPreview.qml`; `SessionWindow.qml` abre el reproductor con `panel = "media"`. Falta verificar y completar continuidad de geometría desde el origen. |
| Stagger y parallax en Biblioteca | Pendiente | `LibraryBrowserLists.qml` interpola selección. La vista activa usa `LibraryCanvas.js`; no se encontró entrada escalonada ni parallax de banner ligados al cambio de plataforma. |
| Compresión, háptica y AquaSimu globales | Pendiente | DCommon contiene `PressBounce`, pero no hay motor AquaSimu ni servicio háptico compartido en el código propio. |

## 03 Lenguaje orgánico y controles

| Requisito | Estado | Evidencia y brecha |
| --- | --- | --- |
| Carátula festoneada | Parcial | `Widgets/AlbumArt.qml` genera un contorno festoneado y preserva proporción con `Image.PreserveAspectCrop`. No tiene rotación condicionada a reproducción ni morph a cuadrado al pausar. |
| Barra de onda reutilizable | Parcial | `Widgets/WaveSeekBar.qml` dibuja una onda y permite arrastrar/botones de dirección. La onda es estática, no deja el gap descrito y no cambia amplitud según pausa o arrastre. |
| Switch, control segmentado, slider, swatch y hero preview propios | Parcial | Existen `TouchSlider.qml`, botones, filas y controles de DCommon. No se encontró la familia completa `AsterSwitch`, `AsterSegmentedControl`, `AsterColorSwatch` y `AsterHeroPreview` con los estados especificados. |

## 04 Audio reactivo

### Implementación del corte 5

- `core/internal/helpers/audio_pulse.go` obtiene RMS en ventanas de 1000 muestras a 24 kHz (24 actualizaciones/s). Captura el monitor de la salida PipeWire mediante `wpctl` y `pw-record`. No guarda ni transmite PCM.
- `AudioPulseService.qml` comparte una captura entre reproductores visibles. Se detiene al pausar, silenciar, perder el primer plano, entrar en juego, bloquear o suspender. Tras 1,5 s de silencio libera la captura y realiza un nuevo intento a los 5 s si sigue siendo necesaria.
- `AudioPulseBorder.qml` suaviza únicamente la opacidad del borde. La opción está desactivada por defecto en Ajustes → Audio y se suspende con movimiento reducido.
- La disponibilidad depende de PipeWire, `wpctl`, `pw-record` y del ejecutable Go de V-Shell. La suspensión se observa mediante logind. El apagado independiente de la pantalla aún depende de que el compositor comunique la pérdida de primer plano o suspenda la sesión.
- Pruebas Go y captura simulada verificadas. Quedan pendientes captura real, apagado de pantalla y mediciones de consumo en la RP5.

| Requisito | Estado | Evidencia y brecha |
| --- | --- | --- |
| Fuente global única de graves/medios/agudos o RMS | Pendiente | `PlayerService.qml` y `MediaSession.qml` proporcionan estado y controles del reproductor. No se encontró `AudioPulseService` ni captura/análisis de amplitud. |
| Borde reactivo aislado sin relayout | Pendiente | `MediaPlayer.qml` usa arte, barra y controles, sin parámetros de pulso de audio. |
| Suspender captura al pausar, ocultar, apagar pantalla o abrir juego | Pendiente | No hay capturador que pueda cumplir ese ciclo. El apagado y consumo deben probarse cuando se implemente. |

## 05 Aplicación por pantallas

| Pantalla | Estado | Evidencia y brecha |
| --- | --- | --- |
| Reproductor | Parcial | `MediaPlayer.qml`, `AlbumArt.qml`, `WaveSeekBar.qml`, `TransportControls.qml`. Faltan morph, onda activa, pulso y controles de presión unificados. |
| Bloqueo | Parcial | `LockPreview.qml` tiene gesto, zoom de salida, notificaciones y control de isla. Falta comprobar transformación continua de las píldoras y respuesta de AquaSimu. |
| Ajustes | Parcial | `SystemCenter.qml`, `ShellSettings.qml` y páginas específicas existen. Faltan la familia visual completa de controles y el resumen/preview descritos. |
| Inicio y Biblioteca | Parcial | `HomeBoard.qml`, `GridEditor.qml`, `LibraryView.qml` y `LibraryController.qml` cubren cuadrícula, edición y catálogo. Faltan foco global, inercia compartida, stagger y parallax. |

## 06 Arquitectura y composición

| Capa o regla | Estado | Evidencia y brecha |
| --- | --- | --- |
| Propiedades y tema | Parcial | `DesignTokens.js` y `Theme.qml` centralizan parte del estilo. Persisten valores de duración, radios y tamaños dentro de vistas, por ejemplo `WaveSeekBar.qml` y `ElementHost.qml`. |
| Primitivas y modificadores enchufables | Parcial | Hay widgets compartidos, geometría en `Motion/` y física disponible en DCommon. Las piezas propias mezclan dibujo, presión y navegación. |
| Componentes sin acceso directo a servicios | Parcial | `MediaPlayer.qml` recibe `session` e `ink`, una separación útil. El patrón no está formalizado para todos los controles. |
| Widgets conectados y pantallas de composición | Parcial | `Modules/` y `Services/` separan gran parte del trabajo. `SessionWindow.qml` todavía enruta acciones y estado de panel en unas 390 líneas; Biblioteca concentra presentación en su Canvas. |
| Ciclo de vida automático de efectos | Pendiente | Debe definirse para las nuevas animaciones continuas y el futuro servicio de audio. |

### Corte de integración de pantallas

- Biblioteca conserva el carrusel horizontal de plataformas y la lista vertical. Las filas entran escalonadas al cambiar de plataforma y el banner usa recorte proporcional con desplazamiento limitado por un resorte compartido.
- Inicio utiliza resortes compartidos para recolocar elementos durante la edición de páginas finitas. El desplazamiento del tablero infinito mantiene respuesta directa.
- Bloqueo anima la expansión de la isla y del reproductor desde su posición compacta. El movimiento reducido aplica los destinos sin animación.
- Las pruebas de geometría JavaScript y el análisis sintáctico QML pasan. Queda pendiente comprobar la navegación y el aspecto en Niri y en la RP5, además de medir tiempos de cuadro y consumo. El arranque fuera de pantalla no valida la composición Wayland.

### Corte 6 — Háptica y AquaSimu

- La háptica usa el comando `rumble` de Dconsole. El router distingue foco, confirmación y límite cuando conoce la selección de Inicio o Biblioteca. Los pulsos tienen intensidad configurable, límite de frecuencia y una sola solicitud pendiente. Se desactiva durante juegos y bloqueo.
- La opción está desactivada por defecto en Ajustes → Controles. Requiere Dconsole y un dispositivo compatible. Una respuesta de error suspende los pulsos hasta reconectar. En Niri aislado se requiere la autorización explícita de captura del mando mediante `ASTER_NIRI_GRAB_GAMEPAD=1`.
- AquaSimu dibuja ondas analíticas breves sobre el fondo al tocar, cambiar de página o plataforma, mover el foco e iniciar música. El shader se carga durante el efecto y se libera al terminar. Se desactiva con movimiento reducido, renderizado por software, juego, bloqueo y pérdida de primer plano.
- La opción AquaSimu está en Ajustes → Apariencia y comienza desactivada. Regenerar el shader con `make shaders`.
- Se verificaron los perfiles, la limitación de pulsos con un backend simulado, la compilación del shader y el arranque QML por software. Falta probar el motor de la RP5 con Astra OS y medir latencia, imagen y consumo en GPU real.
- Referencias de capacidades [Linux Force Feedback](https://docs.kernel.org/6.0/input/ff.html) y [ROCKNIX para RP5](https://rocknix.org/devices/retroid/retroid-pocket-5/). La compatibilidad de ROCKNIX no confirma la de Astra OS.

## Riesgos de integración

1. El documento 06 sugiere un `core/` visual, pero el `core/` actual aloja el ejecutable Go. El plan conserva `core/` para Go y organiza la interfaz dentro de `quickshell/`.
2. El requisito de `AsterWaveSlider` reutilizable para música, batería, volumen y brillo necesita contratos distintos. El dibujo y la interacción pueden compartirse; la edición y la disponibilidad se inyectan por propiedades.
3. Una máscara o un efecto de GPU sobre texto puede rasterizarlo y degradar nitidez. Mantener texto y controles fuera de la textura del efecto, según `AGENTS.md`.
4. Los cambios de foco y transformación deben convivir con Canvas, ventanas Wayland y el overlay de juego. El origen y destino visual se miden dentro de una misma superficie o se usa continuidad perceptual cuando el compositor obliga a separar ventanas.
