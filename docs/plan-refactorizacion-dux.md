# Plan correctivo para AsterShell con Dux Shell Starter

> Estado de ejecución y pendientes en [tasks/todo-dux-correctivo.md](../tasks/todo-dux-correctivo.md). El diagnóstico siguiente describe el punto de partida.

## Diagnóstico y alcance

La migración anterior dejó carpetas con nombres similares a Dux, una copia de DCommon y un puente de color. La composición sigue en `quickshell/SessionWindow.qml` con 1386 líneas, frente a 1361 del antiguo `shell.qml`. En el código propio solo se usa `DC.Style` y un `Dux.DButton`. El arranque en Niri confirmó que las rutas principales cargan, pero no valida una adopción completa de los contratos de Dux.

Este plan reemplaza el criterio de “archivo movido” por “responsabilidad separada y flujo comprobado”. Parte del código y del estado que existen hoy. No cambia la interfaz ni los datos durante la planificación.

Se obtuvo y comparó el starter en la revisión
`4dee51cd3d94d5c3ab58b9410bd950fe07ce1d59`. El inventario de decisiones
implementadas está en [dux-port-map.md](dux-port-map.md). La estructura de
pantallas de Aster se adapta al contrato de Dux sin convertir la shell en
un plugin de DMS.

La referencia anterior se conserva en Git en
`c7375786faaf010ea46f4187a605124208858c3e`. Se capturó desde un archivo de esa
revisión en Niri virtual a 720p y 1080p. Las capturas locales están en
`.dev-state/migration-baseline/`. Para repetirlas usa
`./dev/visual-check/capture-baseline.sh`. La instrumentación de captura solo
modifica la copia temporal e incluye una vista previa del bloqueo.

Las pruebas visuales aceptan `ASTER_VISUAL_WALLPAPER=light` o `dark` para
comprobar el contraste sobre fondos deterministas. `ASTER_VISUAL_SCALE=140`
amplía la interfaz y `ASTER_VISUAL_LOCK_TEST=1` verifica la adquisición del
bloqueo en el compositor anidado.
El verificador también captura la ficha y la vista previa de bloqueo. Las rutas
IPC `vshell detail` y `vshell lockPreview` permiten abrirlas desde la sesión de prueba.
Las capturas de contraste se pueden comparar con
`python3 dev/visual-check/verify-wallpapers.py RUTA_CLARA RUTA_OSCURA`.
Para probar conjuntamente un juego de prueba, Dconsole real y el overlay de
Niri usa `ASTER_VISUAL_QUICK=1 ASTER_VISUAL_REAL_DCONSOLE=1 dev/visual-check/run.sh`.
La prueba ejecuta Dconsole sin red ni dispositivos físicos, con datos temporales.
Comprueba el foco, la capa Wayland, la sesión activa, la confirmación del
overlay, la identificación de la ventana, la captura y el cierre de la sesión.

## Reglas de decisión

Cada archivo recibe una ficha en `docs/dux-port-map.md` con su responsabilidad, consumidores, estado persistido, dependencias, decisión y prueba. Las decisiones son las siguientes.

| Decisión | Cuándo se aplica | Casos de AsterShell |
| --- | --- | --- |
| Conservar | Lógica propia con contrato claro y sin equivalente compartido | Catálogo de Dconsole, cuadrícula de Inicio, persistencia de arte por juego, generador de collage |
| Adaptar | Lógica útil con dependencias directas de la ventana o del tema anterior | Servicios de audio, batería, red, wallpaper, mando, avisos, bloqueo y actualizaciones |
| Sustituir por DCommon | Control genérico cubierto por su contrato de tema, foco y entrada | Botones, sliders, toggles, campos, filas de ajustes, listas, carruseles y calendario |
| Reescribir | Acoplamiento que impide separar pantallas o probar navegación | Estado `panel`, acciones globales, foco, creación de ventanas y transiciones dentro de `SessionWindow.qml` |
| Mantener como widget propio | Forma e interacción que definen la identidad de V-Shell | Frame y muescas, isla dinámica, esquinas de foco, composición proporcional de artes |

Se comparará cada control actual con el candidato de DCommon usando las mismas condiciones. Debe cubrir tema, escala, mando, teclado, ratón, tacto, movimiento reducido y estados sin servicio. Si necesita una adaptación, quedará en un wrapper pequeño con un contrato documentado. Se elimina el duplicado tras comprobar el reemplazo.

## Estructura objetivo

```text
quickshell/
  shell.qml                    entrada, inyección de contratos y ventanas principales
  Common/                     tema, métricas, navegación y acciones compartidas
  DCommon/                    revisión fijada de la biblioteca externa
  Services/
    Dconsole/                 único acceso al daemon y al catálogo
    Input/                    mando, teclado, puntero y foco
    System/                   audio, red, energía, medios y avisos
    Settings/                 esquema, lectura y migraciones
    Artwork/                  caché, carga y escalado proporcional
    Lock/ Updates/            integración con el sistema
  Modules/
    Home/                     páginas, cuadrícula, edición y widgets
    Library/                  plataformas, lista de juegos, ficha y arte
    Island/ Media/            estado y reproducción
    SystemCenter/             aplicaciones y formularios
    Game/ Lock/               overlay y bloqueo
  Widgets/                    frame, foco, isla y controles propios
  Motion/                     geometría y tiempos compartidos
core/                         supervisor y CLI, solo ciclo de vida
```

`shell.qml` debe limitarse a instanciar servicios, enlazar DCommon y crear las superficies. El enrutador, la selección y las acciones viven en `Common/`. Cada módulo declara propiedades de entrada y emite acciones. No debe escribir el estado interno de otro módulo. Dconsole mantiene la autoridad de juegos, scraper, sesiones y mando. El supervisor Go no duplica esas funciones.

## Cortes de implementación

### 0. Congelar la referencia y auditar contratos

- Crear una rama o worktree de refactorización y registrar el commit de AsterShell, DCommon y la fuente exacta del starter.
- Capturar Inicio, Biblioteca, ficha, isla, ajustes, overlay y bloqueo en Niri aislado a 720p y 1080p. Guardar un conjunto de preferencias y arte de prueba.
- Rellenar `docs/dux-port-map.md` para cada QML, JS y servicio. Añadir la API real de los componentes DCommon elegidos.
- Cierre cuando el inventario identifique todos los consumidores y se pueda reproducir el estado inicial.

### 1. Completar la base compartida

- Decidir una sola forma de fijar DCommon, con licencia y actualización reproducible. Evitar copias divergentes.
- Completar la inyección de `DC.Style.theme`, `DC.Style.settings` y los backends `I18n`, `Paths`, `Log` y `Host` que los componentes elegidos requieran. Usar stubs explícitos para capacidades ausentes.
- Mapear colores, parejas de contraste, tipografía, densidad, radios, escala y movimiento reducido desde el tema V-Shell. Mantener AMOLED, Oscuro y Claro.
- Montar una galería con DButton, DSlider, DToggle, DListView y SettingsRow en los tres modos y dos escalas.
- Cierre cuando la galería cargue con el runtime instalado, sus controles respondan a los cuatro medios de entrada y no existan colores de reserva inesperados.

### 2. Extraer navegación y ciclo de ventanas

- Sustituir el estado disperso `panel` por un enrutador que registre pantalla, modal, retorno, foco anterior y origen de la transición.
- Separar ventanas de Inicio, overlay y bloqueo según sus requisitos de Wayland. Mantener el overlay en la instancia aislada de Niri durante las pruebas.
- Traducir acciones de teclado, mando, ratón y tacto a comandos comunes. Resolver foco, volver y selección en un solo lugar.
- Centralizar duraciones, curvas y variante de movimiento reducido.
- Cierre cuando Inicio → Biblioteca → ficha → Inicio, ajustes y overlay funcionen sin referencias cruzadas entre pantallas. `SessionWindow.qml` debe quedar como composición breve y sin lógica de cada aplicación.

### 3. Migrar un flujo vertical de Inicio

- Extraer página, tabla, host de elementos y editor. Mantener múltiples páginas y modo infinito con la misma representación de celdas.
- Integrar el widget de juego, el wallpaper que sigue al foco y el registro de elementos personalizados.
- Usar componentes DCommon para acciones genéricas y conservar el frame, foco y recorte de arte propios.
- Cierre con mover, redimensionar, configurar, guardar y recargar un widget mediante mando, teclado, ratón y tacto. El arte nunca se deforma.

### 4. Migrar Biblioteca y arte

- Mantener plataformas horizontales con iconos grandes y lista vertical de juegos, más ficha y acciones rápidas.
- Hacer que lista, carrusel y formularios usen controles DCommon donde cumplen el contrato. Mantener presentación propia del arte.
- Unificar la carga de portada, banner y fondo. Aplicar ajuste o recorte proporcional, tamaños globales y excepciones por juego. La caché del collage se invalida al cambiar el catálogo o un override.
- Cierre con añadir biblioteca, scraper, editar y restaurar arte, favorito, ficha y lanzamiento probados contra Dconsole aislado. Verificar imágenes verticales, cuadradas y panorámicas.

### 5. Migrar sistema, isla y medios

- Componer el Centro del sistema con páginas y filas de ajustes DCommon. Cada acción debe abrir la página anunciada.
- Mantener la isla compacta y expandida, sus muescas y la continuidad con el frame. Separar notificaciones, batería, calendario y reproductor en módulos con entradas claras.
- Centralizar estado de PipeWire, NetworkManager, UPower, MPRIS y avisos en servicios adaptadores. Mostrar estados desconectados.
- Cierre con rutas de ajustes, reproducción, perfiles de energía y notificaciones probadas sin solapamientos a las resoluciones objetivo.

### 6. Migrar overlay y bloqueo

- Reusar tema, foco y movimiento de los módulos anteriores. El overlay conserva información del juego y acciones de captura, logros y salida.
- Compartir el diseño de vista previa y bloqueo real sin compartir credenciales ni procesos de autenticación con la UI normal.
- Cierre con overlay y Dconsole dentro de Niri aislado, suspensión/reanudación y bloqueo PAM real verificados sin tocar la sesión principal.

### 7. Integración, limpieza y publicación local

- Validar supervisor, actualizador Git, rollback y rutas QML desde una copia temporal. Asegurar que el ciclo de vida no desplaza la autoridad de Dconsole.
- Eliminar controles y puentes duplicados únicamente cuando sus consumidores migren. Actualizar README, AGENTS.md, guía de widgets y avisos de terceros.
- Ejecutar pruebas JS/Python/Go, QML de integración, lint con tooling de Quickshell y revisión visual comparada en Niri. Registrar fallos y capturas.
- Cierre cuando ninguna ruta antigua siga en ejecución, todos los datos de prueba carguen y los flujos de Inicio, Biblioteca, sistema, juego y bloqueo superen sus criterios.

## Puertas de calidad

Cada corte debe aportar un flujo utilizable y un cambio revisable. La prueba debe cubrir la conducta, la persistencia y el retorno, además del arranque. Las capturas revisan fondos claros y oscuros, 720p y 1080p, escala ampliada y modos AMOLED, Oscuro y Claro. El arte conserva proporción y las superficies mantienen contraste. Las pruebas de autenticación requieren una sesión aislada y credenciales introducidas por el propietario.

El porteo se considerará completo cuando el mapa de componentes indique qué piezas de DCommon se adoptaron, cuáles se conservaron por identidad propia y por qué, y cuando el árbol viejo pueda retirarse sin cambiar los flujos del usuario.
