# Aster Shell

Shell experimental para consolas portátiles, construida con Quickshell y QML. Combina Material 3 Expressive, Matugen, una cuadrícula editable y un marco continuo con muescas.

## Ejecutar

Desde el directorio que contiene `AsterShell` y dentro de una sesión Wayland

```bash
./AsterShell/dev/run-niri.sh
```

Abre niri anidado con su propia configuración. **Mod+Shift+E** cierra esa instancia. Para abrir solo la shell como ventana

```bash
./AsterShell/dev/run-shell.sh
```

Desde `AsterShell`, `make build` compila el supervisor Dux y embebe la UI.
Después, `./core/bin/vshell run` inicia la versión embebida. Para desarrollar
con los QML del repositorio usa `./core/bin/vshell -c "$PWD/quickshell" run`.
El lanzador `dev/run-shell.sh` usa esa ruta de desarrollo y compila el supervisor
si falta. Con `ASTER_EMBEDDED=1` inicia la UI embebida.
Consulta [el mapa de porteo](docs/dux-port-map.md) para las decisiones de arquitectura.

Se requiere Go 1.27.3, Quickshell o el runtime Dux instalado, y un compositor
Wayland compatible. Para incluir el runtime nativo usa `make build QTRUNTIME=1`.
Sus dependencias de compilación se detallan en el
[proyecto del runtime](https://github.com/duxlabs-dev/dux-qt-runtime/blob/1e4dee0527af4718b30093e6d2d5c5992ed857b3/BUILD.md).
`make install PREFIX=/usr/local` instala el binario y la unidad de usuario
systemd sin activarla. Puedes iniciarla explícitamente con
`systemctl --user enable --now vshell`.

F11 alterna pantalla completa. Se necesitan Quickshell y, para la vista anidada, niri. Matugen 4 y Python 3 permiten generar las paletas.

## V-Shell y actualizaciones

En **Ajustes → V-Shell** se muestran el creador, la versión y el emblema.
**Buscar actualizaciones** consulta la última versión estable publicada en GitHub.
El canal **Git commits** compara el commit local con `main` cada 30 minutos y avisa
cuando hay cambios. Requiere Git y una copia del repositorio. También permite consultar
manualmente. Cuando hay una actualización, **Actualizar ahora** descarga el destino
seleccionado, avanza la rama `main` y recarga V-Shell. **Ver cambios en GitHub**
abre la página correspondiente. **Restaurar versión anterior** permite volver
al commit previo a la última instalación.

El instalador requiere una copia Git en `main`, limpia y con historial compatible.
Se detiene si hay cambios locales, divergencia o si `main` cambió desde la consulta.
La reversión también requiere una copia limpia y que HEAD siga en el commit instalado.
La configuración de usuario se conserva. Si el binario reside en
`core/bin/vshell` dentro del checkout, el actualizador recompila la UI y el
supervisor con el mismo perfil, reemplaza el binario al terminar y reinicia
V-Shell. Si falla la compilación, restaura el commit anterior y conserva el
binario activo. Se necesitan Go y Make. El perfil nativo requiere conservar
la biblioteca Qt compilada en `core/internal/qtruntimeembed/lib`.
Un binario instalado en `/usr/local` consulta versiones y enlaza sus notas.
Para sustituirlo se requiere reinstalación. La ejecución directa de QML desde
el repositorio puede recargar las ventanas mediante Quickshell.
El repositorio, el creador y la versión se definen en `quickshell/Services/ShellInfo.js`.
Para un repositorio privado se necesita GitHub CLI con una sesión autenticada.
Las versiones publicadas deben usar etiquetas como `v0.1.0`.

## Interacción

- Toca la batería de la barra superior para abrir Energía y la hora para abrir el calendario. Desliza hacia abajo desde la barra para abrir el centro de control.
- El centro se une al marco superior y derecho. El fondo exterior permanece visible alrededor del marco. Toca ×, desliza hacia arriba desde el tirador o pulsa Escape para cerrarlo.
- Energía muestra el estado, la autonomía o el tiempo de carga estimado y la salud cuando UPower los proporciona. Los perfiles requieren un servicio compatible de perfiles de energía y permisos para cambiarlo.
- El calendario permite cambiar de mes, seleccionar un día y volver a hoy. Todavía no sincroniza eventos.
- **Ajustes → Apariencia** permite elegir AMOLED, Oscuro o Claro, un color o una imagen de fondo. AMOLED usa negro puro en el fondo y superficies principales. **Colores del fondo** genera la paleta a partir de la imagen con Matugen.
- **Ajustes → Pantalla** permite ajustar la escala y reducir las animaciones. El centro del sistema reúne Audio, Red, Energía, Capturas y la configuración de Dconsole. Consulta [la guía de navegación y el plan](docs/centro-del-sistema.md).
- E o **Editar inicio** activa la edición. Arrastra los widgets o muévelos con las flechas. **Configurar tabla** permite cambiar filas, columnas, tamaños y propiedades, y añadir o quitar elementos. Enter o Escape termina la edición.
- El sonido usa PipeWire cuando hay una salida disponible. Las notas y la distribución se guardan localmente en el estado de Quickshell.

Biblioteca, actividad y capturas se conectan a Dconsole cuando el daemon está disponible. Red usa NetworkManager. F9 abre la vista de overlay. Consulta [la integración de Dconsole](docs/dconsole.md) para habilitar layer shell y el botón Guide.

## Verificación visual en Niri

Con una sesión Wayland, Gamescope, Niri, Python con Pillow y X11 disponibles,
compila con `make build` y ejecuta `./dev/visual-check/run.sh`.
El verificador abre compositores privados y usa un catálogo Dconsole simulado.
Guarda capturas de Inicio, Biblioteca y overlay a 720p y 1080p en los tres temas
en `.dev-state/visual-check/`. Puedes indicar otra carpeta como primer argumento.
Para una sola prueba usa `ASTER_VISUAL_QUICK=1 ./dev/visual-check/run.sh`.
Para comprobar otra escala añade `ASTER_VISUAL_SCALE=140`. La prueba opcional
`ASTER_VISUAL_LOCK_TEST=1` adquiere el bloqueo solo en el Niri anidado.
La prueba comprueba dimensiones y estado de IPC. Las capturas permiten revisar
visualmente la composición y el contraste.

## Collage de Biblioteca

La tarjeta de Biblioteca en Inicio usa un PNG generado con Pillow (`python3-pillow` en Arch). Se guarda en `$XDG_CACHE_HOME/astershell/collages` o `~/.cache/astershell/collages`. Se reutiliza mientras las portadas locales y el período de seis horas sigan iguales. Al actualizar el catálogo se revisa la caché y se eligen portadas al azar para la siguiente versión. La comprobación periódica ocurre cada 15 minutos.

El generador lee únicamente portadas locales y conserva su proporción mediante recorte. No descarga imágenes. Si no hay portadas locales o Pillow no está disponible, la tarjeta muestra la ilustración de reserva.

## Vista de bloqueo

Abre **Ajustes → Controles → Vista de bloqueo** para probar el diseño. Para bloquear la sesión real usa **Bloquear sesión** o activa **Bloquear al suspender**. El bloqueo real requiere Wayland y PAM, y la suspensión automática requiere logind y `python-dbus-next`. Consulta [la guía](docs/bloqueo.md) para conocer los requisitos y límites.

## Componentes y cuadrícula

La arquitectura, los elementos incluidos y el contrato para crear componentes personalizados se describen en [docs/componentes.md](docs/componentes.md). El ejemplo está en `quickshell/Examples/CustomClock.qml`.

## Paleta y componentes

La interfaz comparte los roles de tema y los controles reutilizables. Consulta [Paleta y componentes](docs/paleta-y-componentes.md).

## Paletas

También se puede generar una paleta desde la terminal

```bash
python3 AsterShell/theme/generate.py --image /ruta/al/fondo.png --mode dark
python3 AsterShell/theme/generate.py --color '#1745ff' --mode light
```

El script escribe `theme/active.json` y Quickshell observa sus cambios. Los colores de Matugen usan `scheme-vibrant`.

La barra central superior ofrece accesos a Inicio, Biblioteca, Recientes, Notas y Ajustes.

## Marco y movimiento

`LiquidFrame.qml` y `StatusIsland.qml` comparten los contornos de `quickshell/Motion/FrameGeometry.js`. `GlassSurface.qml` aplica el tinte y el blur. La geometría y el movimiento se pueden ajustar desde **Diseño → Frame** o mediante los valores de configuración. Consulta [Configurar el frame](docs/frame.md).

Las referencias visuales se conservan en `mockups/`. Las atribuciones figuran en `THIRD_PARTY_NOTICES.md`.

## Avisos de Quickshell

Si Quickshell avisa que se compiló con otra versión de Qt, actualiza o reconstruye el paquete de Quickshell para la versión instalada de Qt. Es un problema del paquete y puede provocar fallos.

El lanzador oculta únicamente el aviso repetitivo de foco de entrada de texto de Qt Wayland. Para verlo de nuevo

```bash
ASTER_SHOW_TEXTINPUT_WARNINGS=1 ./AsterShell/dev/run-shell.sh
```

La configuración usa una identidad estable de Quickshell y migra las preferencias
anteriores asociadas a la ruta QML y a QSettings. La recarga automática de QML
se puede activar con `ASTER_WATCH=1`.

## Comprobaciones

```bash
cd AsterShell
find quickshell -path 'quickshell/DCommon' -prune -o -name '*.qml' -print0 | xargs -0 -r qmllint-qt6 -I quickshell
node tests/layout.test.cjs
node tests/frame.test.cjs
niri validate --config "$PWD/dev/niri.kdl"
```

La dirección visual y las referencias se documentan en [Sistema visual](docs/sistema-visual.md).

## Desarrollo con DCommon

Ejecuta `dev/run-dux-gallery.sh` para revisar botones, filas, listas y controles con los tres modos de apariencia. `make test` ejecuta las pruebas de modelos y servicios. `make smoke` ejecuta las pruebas QML de tema, navegación, Inicio y Centro del sistema con perfiles temporales. Estas pruebas requieren Quickshell y un entorno gráfico compatible.

El [mapa de porteo](docs/dux-port-map.md) y el [seguimiento](tasks/todo-dux-correctivo.md) registran las decisiones y los pendientes de la refactorización.

### Pruebas Qt Quick sin sesión gráfica

Ejecuta `make quick-test` para verificar gestos de desbloqueo y escalado proporcional de portadas. Si la distribución instala el ejecutable en otra ruta, usa `make quick-test QMLTESTRUNNER=/ruta/a/qmltestrunner`. Las pruebas utilizan el renderizador de software de Qt.

### Biblioteca con Dconsole aislado

`make real-library-test` ejecuta el cliente QML y el controlador de Biblioteca contra un Dconsole real con datos temporales. Requiere Linux, bubblewrap, Dconsole y Quickshell. Puedes seleccionar los ejecutables mediante `DCONSOLE` y `QUICKSHELL`. La prueba aísla la red y los dispositivos de entrada, indexa una ROM de prueba, modifica favoritos y lanza un proceso de prueba. El scraping en línea requiere credenciales y conectividad y queda fuera de esta prueba.
