# V-Shell · Dirección visual para la refactorización

Los mockups documentan la dirección acordada. Inicio y el centro de control usan esta dirección en QML. Los estados de juego y Overlay siguen pendientes de integración.

## Superficies

- Una superficie de vidrio teñido para la tabla principal. El wallpaper permanece visible en el exterior y a través del tinte cuando sea legible.
- La isla de estado ocupa la esquina superior derecha. En Inicio puede sobresalir del frame y crecer mediante una muesca continua.
- Al expandirse, la silueta de la isla se prolonga hacia el panel disponible. Estado y panel comparten una superficie continua.
- No se dibujan líneas divisorias alrededor de la isla ni entre su cabecera y el contenido. Se permite un borde exterior tenue para separar la silueta del fondo.
- Las curvas unen la isla, el panel y el frame. Los widgets conservan separación y evitan uniones puntiagudas.
- El tinte se deriva de Matugen. AMOLED, Oscuro y Claro ajustan la base y la opacidad.

## Comportamiento

En Inicio, la isla expandida se integra al frame. En juego, la invocación muestra la misma superficie expandida sobre el juego sin mantener un marco permanente. En Overlay, la isla ocupa la zona derecha de una barra continua con identidad del juego y acciones compactas.

El panel de energía puede mostrar carga, salud, perfiles y volumen cuando los servicios estén disponibles. El centro de notificaciones mantiene su acceso desde la isla.

## Blur y legibilidad

El desenfoque debe tomar el contenido situado detrás de cada superficie y quedar recortado a su silueta. Usar tinte suficiente para conservar el contraste del texto. Evitar capas de vidrio duplicadas sobre la misma zona.

El blur de la escena propia se puede probar en QML. El desenfoque de juegos externos depende del compositor. Si no está disponible, usar una superficie más opaca.

## Referencias

- `mockups/proposals/G-inicio-vidrio.png`
- `mockups/proposals/G-inicio-isla.png`
- `mockups/proposals/G-overlay-vidrio.png`

Los SVG correspondientes y `render_glass.py` permiten reproducir las propuestas.
