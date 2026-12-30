# Guía de interfaz para VApps de consola

Esta guía recoge la dirección visual acordada con el propietario. Sirve para diseñar y revisar nuevas pantallas integradas en la shell. Los mockups HTML y las capturas son propuestas de diseño verificables en navegador. Su existencia no indica que los componentes propuestos estén implementados en QML.

Consultar también [Terminología visual](terminologia.md), [contratos de aplicaciones](../infraestructura-apps.md) y [laboratorio de VApps](../diseno-vapps/README.md). La terminología de Frame, CardInicio y Elementos conserva su alcance documentado.

## Dirección de diseño

- Diseñar primero para una consola con pantalla horizontal y mando. Aprovechar el espacio útil, agrupar información relacionada y evitar paneles grandes con contenido escaso.
- Mantener el Frame compartido y su título conectado. Las acciones de cabecera deben tener un destino claro. Usar pestañas cuando existan secciones que realmente lo necesiten.
- Respetar la composición del propietario cuando entregue un mockup. Registrar las decisiones de distribución, las dudas y las adaptaciones necesarias para otras dimensiones.
- Utilizar colores, tipografía, radios, iconos y materiales del tema activo. Los colores de un boceto pueden distinguir regiones. Confirmar su intención antes de convertirlos en colores fijos.
- Reutilizar los controles de `quickshell/Widgets/` y los roles semánticos de iconos. Revisar DCommon antes de añadir otra implementación de una pieza existente.
- Mantener texto y controles nítidos sobre fondos variables. El material pertenece a cada superficie y sus preferencias conservan el alcance descrito en Terminología visual.

## Formularios y edición

| Situación | Patrón acordado |
| --- | --- |
| Edición sencilla de un elemento | Expandir su tarjeta dentro del área asignada. Mostrar todas las opciones juntas, con Aceptar arriba y Cancelar disponible. |
| Lista con varias tarjetas | Al editar, las demás se desplazan suavemente fuera del área de edición. Al cerrar, recuperar la distribución y el foco. |
| Formulario largo o con dependencias | Usar una pantalla de pasos con progreso, volver, validación y revisión cuando corresponda. |
| Operación con efecto en el sistema | Mostrar el estado del proveedor, errores y confirmación cuando la operación lo requiera. Conservar el borrador si falla. |

En la propuesta de Reloj, el editor ocupa toda la columna de alarmas. Hora, fecha, esfera y cronómetro permanecen visibles a la izquierda. Aceptar aplica el borrador y Cancelar o B lo descartan. El asistente por pasos sigue disponible como patrón para recorridos más largos.

## Movimiento y foco

1. Capturar la posición y el tamaño visibles del elemento antes de expandirlo. Reorganizar el contenido y animar la transición desde esa posición hacia el destino mediante transformaciones.
2. Desplazar suavemente los elementos vecinos y recuperar su posición al cerrar. Retirar del foco los elementos ocultos durante la edición.
3. Mantener el texto legible durante la transición. Evitar escalar de forma persistente el árbol de texto e iconos. Si se usan capas, reservarlas para superficies o arte cuando sean necesarias.
4. Conservar el foco visible con cruceta, teclado, ratón y tacto. A confirma el control enfocado y B vuelve o cancela la edición. Al cerrar, restaurar el foco al elemento de origen.
5. Respetar movimiento reducido. Evitar animaciones superpuestas al cambiar rápidamente de estado y comprobar que el borrador y el foco no se pierdan.

## Integración de transiciones y Frame

La navegación de la shell aporta progreso y preferencias de movimiento. El host consume ese progreso para la entrada y salida mediante opacidad y escala. Conectar una cabecera de VApp a la geometría del Frame sigue siendo una propuesta que requiere un contrato explícito de medidas y acciones. FrameSurface es una superficie visual. La [revisión de Reloj](../diseno-vapps/revision-reloj.md) identifica las conexiones existentes y las propuestas para el rediseño.

## Referencia de Reloj

![Diagrama de la distribución y la expansión de la tarjeta de alarma](imagenes/reloj-edicion.svg)

![Boceto de distribución de Reloj](../diseno-vapps/referencias/reloj-diseno.png)

![Boceto de edición expandida](referencias/reloj-edicion-diseno.png)

![Mockup de Reloj con tema de shell](../diseno-vapps/vistas/clock.png)

![Mockup de edición en la columna derecha](../diseno-vapps/vistas/edicion.png)

La columna izquierda agrupa hora y fecha arriba, esfera y cronómetro abajo. La derecha contiene las tarjetas de alarma con días. El editor expande la tarjeta seleccionada y presenta hora, minutos, período, días y estado. La maqueta permite probar aceptar, cancelar y crear con datos en memoria. La forma de la esfera es una referencia visual.

## Entrega de un diseño a agentes

- Guardar el boceto original en `docs/interfaz/referencias/` con un nombre reconocible. Añadir una descripción textual de las regiones y sus relaciones.
- Registrar el estado de cada decisión como acordada, propuesta o pendiente. Anotar qué proviene del propietario y qué adaptación se eligió para tamaños pequeños.
- Vincular la maqueta y sus capturas. Para diagramas nuevos, usar SVG accesible en `docs/interfaz/imagenes/` cuando aclare límites o transiciones.
- Antes de implementar, localizar la vista QML, el host, los servicios y los controles existentes. Registrar las diferencias entre maqueta e implementación.
- Implementar por partes y verificar navegación, foco, cancelación, estados vacíos, errores y tamaños de consola. Registrar las pruebas realizadas y las que siguen pendientes.
- Mantener separadas las referencias de diseño y la evidencia de funcionamiento. Los datos de ejemplo del HTML viven en memoria y no operan servicios reales.


## Tienda y Centro de software

Las [referencias de Tienda](../diseno-tienda/referencias/) son bocetos de producto. La referencia 02 propone explorar por categorías con filas horizontales de aplicaciones y un selector lateral. La 03 organiza las instaladas en una cuadrícula y la 04 reserva una lista para actualizar, con una acción para todas. Las 01, 05 y 06 muestran fichas con capturas, descripción, procedencia y acciones. Las 07 y 08 muestran instalación e indicador de actividad. Los colores del boceto delimitan regiones y requieren adaptación al tema activo. Los recursos de [RetroArch](../diseno-tienda/assets/) son ejemplos visuales.

### Criterios de diseño propuestos

- Mantener el título dentro del Frame compartido. El selector lateral representa secciones de la misma Tienda. Conservar el contexto de sección y el elemento seleccionado al abrir una ficha y volver.
- En Explorar, ofrecer categorías con filas horizontales de tarjetas. En Instaladas, usar una cuadrícula adaptable. Mantener visible el foco de la tarjeta y desplazarla al área visible con cruceta, teclado o tacto. En tamaños pequeños ajustar columnas y filas al espacio disponible.
- La ficha presenta nombre, icono, origen, versión y acciones disponibles. Mostrar capturas con escala uniforme y recorte proporcional cuando corresponda. Conservar la proporción de todo arte también durante la transición. Si faltan capturas o metadatos, mostrar solo lo disponible.
- En Actualizaciones, listar aplicaciones y acciones por fila. La acción para todas requiere un contrato real de operación por lote y sus resultados antes de habilitarse. Mostrar progreso por operación y el resultado o error de cada aplicación.
- El indicador de actividad puede señalar la aplicación y el estado confirmado por el servicio. Evitar anunciar éxito al iniciar una solicitud. Ofrecer acceso al historial y conservar los estados al salir de la vista. La animación debe respetar movimiento reducido y no ocultar errores.
- Confirmar instalar, actualizar, desinstalar y habilitar remotos. Mostrar proveedor, origen y destino cuando se conozcan. Ofrecer cancelación únicamente para operaciones que la admitan. En sesión aislada o sin permisos de mutación, explicar la limitación y conservar la consulta disponible.

### Estado comprobado en el código

`Modules/Software/SoftwareApp.qml` presenta pestañas Instaladas, Buscar, Actualizaciones y Sistema Atomic, una lista desplazable, confirmación e historial reciente. Usa `SoftwareService.qml` y el supervisor descrito en [Infraestructura de apps](../infraestructura-apps.md). La cuadrícula, las filas por categoría, la ficha multimedia, el selector lateral y el indicador animado de los bocetos siguen siendo propuestas. Los bocetos no establecen que el proveedor exponga categorías, capturas, puntuaciones o una operación de actualización masiva. Comprobar cada capacidad antes de diseñar una acción habilitada. La actualización de Atomic tiene su propio flujo de comprobación y preparación, con reinicio independiente.

## Reloj

La [referencia de Reloj](../diseno-vapps/README.md) y la [revisión técnica](../diseno-vapps/revision-reloj.md) documentan la intención visual. Para consola, agrupar hora y fecha arriba a la izquierda, esfera y cronómetro debajo, y alarmas a la derecha. Adaptar la distribución al ancho disponible y mantener el contenido accesible mediante desplazamiento cuando no quepa. La esfera debe conservar proporción y contraste.

### Criterios de diseño propuestos

- Expandir la tarjeta de alarma seleccionada dentro de la columna derecha. Capturar su geometría visible antes de cambiar el diseño. Desplazar las tarjetas vecinas y retirarlas del foco mientras estén ocultas. Al cerrar, restaurar distribución y foco en la tarjeta de origen.
- El editor contiene hora, minutos, período si corresponde, días y estado. Aceptar valida y guarda el borrador; Cancelar o B lo descartan. Mantener el borrador ante un error. Los días de repetición requieren ampliar el contrato del servicio y conservar compatibilidad con alarmas diarias existentes.
- El cronómetro ofrece iniciar, pausar, vuelta y reiniciar. Mostrar las vueltas al usarlas. El servicio conserva el estado mientras la shell esté en ejecución. Mostrar una acción accesible para detener alarmas sonando.

### Estado comprobado en el código

`Modules/Clock/ClockApp.qml` usa pestañas Hora, Cronómetro y Alarmas. La vista actual ofrece creación por minutos, activación y eliminación de alarmas diarias. La esfera, la vista de dos columnas y el editor expandido con días son propuestas. `Services/System/ClockService.qml` conserva el cronómetro y las alarmas fuera de la vista. `ClockLogic.js` valida hasta 32 alarmas diarias y evita dispararlas dos veces en la misma fecha local. Las alarmas requieren que la shell esté en ejecución y no despiertan el sistema suspendido.

## Frame, movimiento y navegación compartidos

- `SessionWindow.qml` conserva el Frame. `Common/PanelNavigation.qml` gestiona progreso, rutas alojadas y restauración de foco. `Modules/InternalAppHost.qml` carga las VApps registradas y aplica el progreso a opacidad y escala. Mantener una sola superficie de Frame y evitar títulos duplicados al integrar cabeceras.
- `Widgets/FrameSurface.qml` y `Motion/FrameGeometry.js` participan en el dibujo y la geometría. Una acción de cabecera necesita un control enfocable y un destino explícito. Una transición geométrica desde una tarjeta requiere conectar origen, destino y retorno. El host no ofrece ese contrato para todas las VApps.
- Usar `Services/GamepadFocus.js` y los controles existentes. Cruceta mueve el foco entre controles visibles y habilitados, A activa y B cancela el editor o vuelve por la ruta. Desplazar el foco a la zona visible. Al cerrar una ficha, editor o confirmación, recuperar el control de origen cuando siga disponible y disponer de un destino alternativo.
- Respetar movimiento reducido y cambios rápidos de destino. Mantener texto e iconos nítidos y controles salientes fuera de navegación. Usar colores de tema y superficies con contraste en claro, oscuro y AMOLED.
- Verificar navegación con teclado, ratón, tacto y mando, tamaños pequeños y grandes, estados vacíos, desconexión y errores. Las pruebas de navegación aisladas y los mockups no sustituyen la revisión visual ni la prueba física con mando. Registrar qué comprobaciones quedan pendientes.

### Superficies configurables de Reloj y Tienda

Las tarjetas usan `Widgets/SurfaceCard.qml`, compartido con los elementos de Inicio.
Configuración → Apariencia → Superficies y vidrio permite elegir un tipo de tarjeta,
su color y su material. Los tipos de Reloj y Tienda se registran en
`Services/AppSurfaces.js`. Cada tarjeta hereda los ajustes de su app y, después,
los valores generales de elementos. Los ajustes específicos tienen prioridad.
El vidrio admite opacidad, desenfoque y Xray con las mismas fuentes de fondo que Inicio.
La vista previa usa el mismo componente de superficie.

### Conectar superficies al Frame

`Widgets/FrameDock.qml` permite conectar un elemento visual existente mediante
`registry`, `target`, `side` (top, bottom, left, right o auto), `maxGap` y
`padding`. El registro de la sesión transforma las coordenadas al Frame.
La conexión aparece gradualmente al acercarse al borde y desaparece al alejarse.
El elemento conserva su padre, foco e interacción. La isla usa una conexión
exclusiva de prioridad alta mientras está abierta. Tienda conecta su barra
lateral y las apps alojadas conectan su pie. Sin conexiones se conserva el
contorno anterior. El contrato visual no redistribuye el contenido, por lo que
la pantalla debe reservar espacio para sus controles.
