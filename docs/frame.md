# Superficies y vidrio

Consultar [Terminología visual](interfaz/terminologia.md) para las regiones
acordadas y sus diagramas.

Abre **Configuración → Apariencia → Superficies y vidrio**. La vista previa
muestra los cambios en vivo.

| Región | Ajustes |
| --- | --- |
| Frame | Opacidad del wallpaper sobre una base opaca y desenfoque del fondo. |
| CardInicio | Color, material sólido o vidrio, opacidad y desenfoque del vidrio, radio. |
| Elementos | Color, material sólido o vidrio, opacidad y desenfoque del vidrio. Se puede elegir un color por tipo. En las propiedades de cada elemento también se puede sobrescribir su material, opacidad y desenfoque. |

**Xray** está disponible para vidrio en CardInicio y Elementos. En modo normal,
el vidrio toma las capas situadas debajo. Con Xray, toma la imagen del Frame y
su base, omitiendo las superficies intermedias. Opacidad y desenfoque siguen
siendo ajustes independientes. Las propiedades de cada elemento permiten
heredar o sobrescribir la fuente del vidrio.

La opacidad de una superficie no cambia la opacidad del texto, los controles ni
la ventana. El desenfoque requiere un renderizador gráfico compatible. En
renderizado por software se utiliza un fondo sin desenfoque.

Las preferencias se guardan en el estado de Quickshell, en el campo `frameJson`
de `preferences.json`. Los nombres internos heredados `frameMaterial`,
`frameTone` y `glassOpacity` corresponden a CardInicio. `tileMaterial` y
`tileOpacity` corresponden a Elementos. Las antiguas preferencias de borde
exterior se descartan al cargar.

La validación está en `quickshell/Services/FrameSettings.js`. La composición
está en `SessionWindow.qml`, `Widgets/CardBackdrop.qml` y
`Widgets/FrostedElement.qml`. La vista previa usa los mismos componentes.

## Elementos fuera de Inicio

Configuración usa tarjetas independientes para Navegación y Contenido. Ambas
heredan los ajustes de Elementos y admiten sobrescrituras por tipo. CardInicio
se reserva para el panel de Inicio. Consultar la
[composición de Configuración](interfaz/terminologia.md#configuración) para
los identificadores y puntos de integración.
