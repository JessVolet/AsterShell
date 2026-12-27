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

F11 alterna pantalla completa. Se necesitan Quickshell y, para la vista anidada, niri. Matugen 4 y Python 3 permiten generar las paletas.

## V-Shell y actualizaciones

En **Ajustes → V-Shell** se muestran el creador, la versión y el emblema.
**Buscar actualizaciones** consulta la última versión estable publicada en GitHub.
El canal **Git commits** compara el commit local con `main` cada 30 minutos y avisa
cuando hay cambios. Requiere Git y una copia del repositorio. También permite consultar
manualmente. La opción para ver cambios abre GitHub. Ningún canal instala archivos
ni modifica la copia local.
El repositorio, el creador y la versión se definen en `system/ShellInfo.js`.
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

## Collage de Biblioteca

La tarjeta de Biblioteca en Inicio usa un PNG generado con Pillow (`python3-pillow` en Arch). Se guarda en `$XDG_CACHE_HOME/astershell/collages` o `~/.cache/astershell/collages`. Se reutiliza mientras las portadas locales y el período de seis horas sigan iguales. Al actualizar el catálogo se revisa la caché y se eligen portadas al azar para la siguiente versión. La comprobación periódica ocurre cada 15 minutos.

El generador lee únicamente portadas locales y conserva su proporción mediante recorte. No descarga imágenes. Si no hay portadas locales o Pillow no está disponible, la tarjeta muestra la ilustración de reserva.

## Vista de bloqueo

Abre **Ajustes → Controles → Vista de bloqueo** para probar el diseño. Para bloquear la sesión real usa **Bloquear sesión** o activa **Bloquear al suspender**. El bloqueo real requiere Wayland y PAM, y la suspensión automática requiere logind y `python-dbus-next`. Consulta [la guía](docs/bloqueo.md) para conocer los requisitos y límites.

## Componentes y cuadrícula

La arquitectura, los elementos incluidos y el contrato para crear componentes personalizados se describen en [docs/componentes.md](docs/componentes.md). El ejemplo está en `examples/CustomClock.qml`.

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

`LiquidFrame.qml` y `StatusIsland.qml` comparten los contornos de `motion/FrameGeometry.js`. `GlassSurface.qml` aplica el tinte y el blur. La geometría y el movimiento se pueden ajustar desde **Diseño → Frame** o mediante los valores de configuración. Consulta [Configurar el frame](docs/frame.md).

Las referencias visuales se conservan en `mockups/`. Las atribuciones figuran en `THIRD_PARTY_NOTICES.md`.

## Avisos de Quickshell

Si Quickshell avisa que se compiló con otra versión de Qt, actualiza o reconstruye el paquete de Quickshell para la versión instalada de Qt. Es un problema del paquete y puede provocar fallos.

El lanzador oculta únicamente el aviso repetitivo de foco de entrada de texto de Qt Wayland. Para verlo de nuevo

```bash
ASTER_SHOW_TEXTINPUT_WARNINGS=1 ./AsterShell/dev/run-shell.sh
```

La configuración usa un archivo de estado propio y migra las preferencias antiguas de QSettings. La recarga automática de QML se puede activar con `ASTER_WATCH=1`.

## Comprobaciones

```bash
cd AsterShell
qmllint-qt6 shell.qml components/*.qml system/*.qml elements/*.qml menus/*.qml examples/*.qml
node tests/layout.test.cjs
node tests/frame.test.cjs
niri validate --config "$PWD/dev/niri.kdl"
```

La dirección visual y las referencias se documentan en [Sistema visual](docs/sistema-visual.md).
