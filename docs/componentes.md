# V-Shell · Arquitectura de Inicio

El proyecto conserva el nombre de carpeta AsterShell. La infraestructura de Inicio se divide en estas áreas.

| Carpeta | Responsabilidad |
| --- | --- |
| `quickshell/Motion/` | Geometría compartida y movimiento de superficies. |
| `quickshell/Widgets/` | Superficies, marco, host y controles básicos. |
| `quickshell/Modules/Home/` | Inicio, editor y propiedades de elementos. |
| `quickshell/Services/` | Estado, distribución, registro y adaptadores del sistema. |
| `quickshell/Modules/Home/Elements/` | Contenido QML de los widgets. |
| `quickshell/Examples/` | Ejemplo de elemento personalizado. |
| `theme/` | Generación y roles de Matugen. |

## Cuadrícula

La distribución se guarda en el estado de Quickshell como un objeto con versión, columnas, filas y elementos. Cada instancia tiene `id`, `type`, `x`, `y`, `w`, `h`, `options` y `style`. Las coordenadas y tamaños se expresan en celdas. Dos instancias del mismo tipo tienen IDs distintos.

El editor permite entre 1 y 20 filas y columnas. Usa **Editar inicio** y después **Configurar tabla**. En las pestañas puedes cambiar dimensiones, añadir y quitar elementos, modificar su tamaño y ajustar sus propiedades. Cada instancia puede elegir una acción al pulsar o conservar la acción de su tipo. Arrastra para mover elementos durante la edición. Las flechas también permiten mover el elemento seleccionado.

El motor intenta conservar posiciones y reubica elementos desplazados. Si un cambio no cabe, conserva la distribución anterior. Añadir busca espacio libre y reduce el tamaño inicial cuando hace falta. La migración acepta el formato antiguo de 4 × 3. Un tipo personalizado ausente conserva su espacio y datos mediante un elemento de sustitución.

## Elementos incluidos

- **Icono estático**. Biblioteca, ajustes, recientes, conexiones, audio, notas, diseño y juego. El tipo juego admite título, icono e ID de aplicación de escritorio para abrir con `gtk-launch`.
- **Datos dinámicos**. Reloj, calendario, batería y música usan los servicios disponibles. El reloj, el calendario, la batería y la música alternan vistas cuando hay información.
- **Colecciones**. Fotos acepta rutas de imágenes, una por línea. Amigos muestra nombres de una lista local. Ambos pueden alternar elementos.

El intervalo se configura en segundos por instancia, entre 1 y 3600. Música lee metadatos de MPRIS. La lista de amigos es local y aún no sincroniza presencia.

## Crear un elemento

1. Crea un QML que herede de `quickshell/Modules/Home/Elements/ElementContent.qml`. El host suministra `element`, `services` y `theme`. Los valores editables están en `options` y `style`.
2. Registra el tipo en `quickshell/Services/CustomElements.js`. Usa una ruta relativa a la raíz de Quickshell y un identificador único.
3. Abre **Configurar tabla → Añadir** y selecciona el tipo.

Ejemplo de registro para `quickshell/Examples/CustomClock.qml`

```js
var elements = [
    {type:"custom-clock", label:"Mi reloj", source:"Examples/CustomClock.qml",
     size:[2,1], action:"calendar", interval:5}
];
```

El host pasa el tamaño disponible y recorta el contenido. El contenido puede usar `accent`, `options`, `style` y los datos de `services`. El editor ofrece fondo, acento y radio de esquina. Para alternar páginas, implementa `function pageCount() { return 2 }` y usa `pageIndex`. El temporizador de la clase base aplica el intervalo.

Para controles interactivos, define `handlesInput: true` y emite `actionRequested(action, payload)` cuando corresponda. Durante la edición el host reserva los gestos para mover el elemento. Las acciones conocidas se enrutan en `openAction` de `quickshell/SessionWindow.qml`. Añade allí cualquier acción nueva. Los componentes registrados son código QML local de confianza.

## Verificación

```bash
node tests/layout.test.cjs
find quickshell -path 'quickshell/DCommon' -prune -o -name '*.qml' -print0 | xargs -0 -r qmllint-qt6 -I quickshell
niri validate --config "$PWD/dev/niri.kdl"
```
