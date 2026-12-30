# Sistema visual de V-Shell

Para los nombres visuales vigentes de Inicio, consultar [Terminología visual](interfaz/terminologia.md). Las menciones históricas a contornos y muescas en esta página describen geometría; no establecen nombres de superficies ni opciones de personalización.

## Referencias

- [Dux Shell](https://github.com/duxlabs-dev/dux-shell) es la referencia principal para superficies conectadas, geometría y blur. Las adaptaciones existentes figuran en `THIRD_PARTY_NOTICES.md`.
- [Material 3 Expressive](https://m3.material.io/styles/motion) guía el movimiento, las formas y la jerarquía de color. [Formas](https://m3.material.io/styles/shape/overview-principles).
- [quickshell-materialui](https://github.com/ps2string/quickshell-materialui) sirve como referencia de interacciones en Quickshell.
- [material-components-qml](https://github.com/sudoevolve/material-components-qml) sirve como referencia de composición de controles y colores dinámicos.
- [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland) sirve como referencia de organización de una interfaz Quickshell orientada a la usabilidad. Su repositorio declara GPL-3.0. No se ha incorporado código de ese proyecto.

## Implementación

- `quickshell/Services/Theme/Theme.qml` expone los roles de Matugen y las superficies semánticas. Los pares de fondo y texto se mantienen juntos.
- `quickshell/Services/DesignTokens.js` concentra escalas de forma, espacio, tipografía y movimiento. Los componentes pueden usar `theme.tokens` o importar el archivo.
- `quickshell/Motion/` calcula las siluetas del frame y las transformaciones. `GlassSurface` dibuja la silueta y recorta el blur.
- `quickshell/Widgets/` contiene controles reutilizables. `Glyph` recibe su color del control que lo contiene. `IconAction`, `ActionChip` y `QuickTile` ofrecen foco y activación por teclado.
- `SystemData` reúne los adaptadores `PowerService`, `AudioService` y `PlayerService` para los widgets. `quickshell/Services/` también guarda preferencias. `quickshell/Modules/` organiza las pantallas y contiene los widgets de Inicio.

Para añadir un control, reutiliza los roles del tema y los tokens. Mantén los datos y las acciones del sistema en los adaptadores. El frame conserva sus parámetros de movimiento y blur configurables. Las imágenes de portada y los colores elegidos explícitamente por el usuario pueden conservar sus colores propios.

## Inicio y biblioteca

El inicio usa una cuadrícula de widgets y juegos. Los juegos cuadrados llenan
su superficie mediante recorte proporcional. Los elementos anchos pueden usar
su banner y una portada pequeña. El nombre del juego enfocado aparece junto
a Biblioteca.

`FocusCorners` dibuja el foco de los elementos con trazos vectoriales.
`FocusWallpaper` carga el fondo del juego en un búfer antes de hacer la
transición. Usa el arte de fondo personalizado cuando existe y vuelve al fondo
general si falta o falla la imagen. En Inicio, `homeFramePath` dibuja un único
contorno bajo el encabezado, sin pestaña elevada. El wallpaper permanece visible
dentro y fuera del frame. El centro de control conserva su muesca al expandirse.

La preferencia de fondo dinámico se encuentra en **Ajustes → Apariencia**.

Biblioteca organiza los juegos en una cuadrícula por plataforma. La cruceta
permite pasar entre la cuadrícula, el selector de plataformas y las acciones.
Las portadas mantienen su proporción al recortarse.
