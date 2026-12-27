# V-Shell · Visión y fases

Propuesta de diseño para una shell de consola portátil. AsterShell es el nombre actual del proyecto en el repositorio. V-Shell es el nombre usado en estos estudios visuales.

## Estados de uso

### 1. Inicio / Sistema

El sistema tiene el foco. Presenta juegos, biblioteca, ajustes y componentes editables.

- La cuadrícula admite tamaños y posiciones configurables. El usuario puede mover widgets y guardar la distribución.
- La composición puede variar. Una topbar permanente es opcional.
- La isla de estado puede sobresalir del frame y expandirse hacia el contenido. En reposo también debe funcionar una barra superior derecha recta.
- El botón **Editar diseño** queda en la zona inferior de la interfaz de inicio, con acceso por tacto y mando.
- El wallpaper y la superficie de la cuadrícula se configuran por separado. El marco evita anillos de fondo superpuestos.

### 2. In game

El juego ocupa toda la pantalla. La interfaz de V-Shell se oculta al entrar.

- Una notificación breve puede aparecer como isla flotante y desaparecer sin robar el foco.
- Un gesto desde la esquina invoca directamente la isla expandida. La presentación conserva el lenguaje visual del inicio, adaptada al juego y sin marco permanente.
- La isla ofrece estado, energía, controles rápidos y notificaciones. Al cerrarla se devuelve el foco al juego.
- La activación por mando o atajo complementa el gesto para pantallas sin tacto.

### 3. Overlay

El usuario invoca el menú rápido del juego. Se muestra un frame sobre el juego con acciones propias de la sesión.

- Arriba a la izquierda aparecen el icono, nombre del juego y tiempo jugado.
- Arriba a la derecha aparece la isla compacta como barra de estado secundaria.
- El menú ofrece opciones, captura, logros y salida del juego. La salida puede pedir confirmación.
- Cerrar el overlay devuelve el foco al juego. Abrir la isla desde su barra es una acción independiente.

## Transiciones

| Origen | Acción | Destino |
| --- | --- | --- |
| Inicio | Abrir juego | In game |
| Inicio | Deslizar desde la esquina o pulsar estado | Isla expandida conectada al frame |
| In game | Deslizar desde la esquina | Isla expandida flotante |
| In game | Invocar menú rápido | Overlay |
| Overlay | Cerrar | In game |
| Overlay | Salir del juego | Inicio, cuando termine la sesión |

La isla es una capa contextual. El overlay es un menú de sesión con su propio foco. Una notificación breve no cambia el estado principal.

## Centro de notificaciones

- Vista breve con origen, resumen y tiempo. Se agrupa cuando llegan varios avisos.
- Historial accesible desde la isla con acciones disponibles, descartar y limpiar.
- No molestar silencia avisos emergentes según preferencias. El historial puede seguir disponible.
- En juego, el aviso no toma el foco ni intercepta controles por defecto.

## Fases de entrega propuestas

1. **Lenguaje visual.** Cerrar geometría del frame, isla compacta y expandida, movimiento, tipografía, AMOLED/Oscuro/Claro y uso de wallpaper. Validar con mockups de los tres estados.
2. **Inicio editable.** Cuadrícula adaptable, navegación táctil y por mando, persistencia, biblioteca y botón de edición inferior. Verificar tamaños y desplazamientos con distintas resoluciones.
3. **Isla y servicios.** Energía, reloj, audio y notificaciones reales. Historial, No molestar y gestos con alternativas de entrada. Definir permisos y estados sin servicio.
4. **Sesión de juego y overlay.** Lanzar y seguir una sesión, mostrar datos del juego, abrir y cerrar el frame, capturar pantalla, integrar logros cuando exista proveedor y salir con seguridad.
5. **Consola portátil.** Probar en RP5 y equipos similares. Ajustar escalado, zonas táctiles, mando, consumo, suspensión y recuperación de foco.

## Consideraciones técnicas

El compositor determina qué superficies pueden aparecer sobre juegos a pantalla completa y qué gestos globales están disponibles. Hay que validar estas capacidades en niri y en los compositores objetivo. Las capturas y la integración de notificaciones pueden requerir servicios o permisos del sistema. Los logros dependen del proveedor del juego.

## Estudios visuales

En `mockups/proposals/` se incluyen `F-sistema`, `F-sistema-expandido`, `F-juego` y `F-overlay`. Son estudios estáticos. El prototipo funcional conserva su implementación actual hasta cerrar esta dirección.

## Revisión visual con vidrio

Los estudios `G-inicio-vidrio`, `G-inicio-isla` y `G-overlay-vidrio` exploran superficies translúcidas con tinte, desenfoque de fondo y bordes suaves. El overlay concentra identidad, acciones y estado en una barra continua para dejar visible el juego. La edición del inicio se abre desde ajustes o mediante pulsación prolongada.

El desenfoque de elementos de la propia escena se puede prototipar en QML. Para desenfocar contenido de un juego externo hay que comprobar el soporte del compositor y sus permisos. Si no hay soporte, se usará una superficie translúcida más opaca para conservar la legibilidad.
