# Terminología visual de AsterShell

Esta guía fija los nombres acordados para describir la interfaz a los agentes.
La primera referencia es **Inicio**. La captura anotada del propietario tiene
prioridad para interpretar los nombres de esa pantalla.

![Captura anotada de Inicio](referencias/inicio-anotado.png)

## Inicio

![Diagrama de las superficies de Inicio](imagenes/inicio-capas.svg)

| Nombre | Qué identifica | Alcance |
| --- | --- | --- |
| Wallpaper | Imagen de fondo de la shell | Arte situado detrás de la interfaz. Puede ser visible en el Frame y a través de superficies translúcidas. |
| Frame | Área general de la shell donde se ve el wallpaper alrededor de los paneles | Es la región señalada en la captura. No significa el borde físico de la ventana ni la tarjeta de Inicio. |
| CardInicio | Panel que agrupa la cuadrícula de Inicio | Su superficie queda detrás de los elementos y dentro del Frame. |
| Elemento | Cada tarjeta, widget o juego de la cuadrícula | Biblioteca, Audio y Ajustes son ejemplos independientes. Usar «Elementos» para el conjunto. |

El encabezado, los controles de estado y el pie son componentes de la shell.
No confundirlos con los elementos de la cuadrícula. Los colores del diagrama
solo distinguen regiones y no prescriben el tema visual.

### Alcance de los ajustes

![Tres ejemplos de alcance de los ajustes](imagenes/inicio-alcance.svg)

- Un ajuste del Frame afecta a su propia superficie, cuando exista ese ajuste.
- Los ajustes de CardInicio pertenecen al panel. No deben modificar por
  implicación el wallpaper ni los elementos.
- Los ajustes de elementos se aplican a su alcance declarado. Distinguir el
  valor predeterminado de la cuadrícula y una personalización de una sola instancia. Las propiedades del elemento permiten sobrescribir material, opacidad y desenfoque.
- La transparencia permite ver las capas inferiores. Al cambiar una superficie,
  conservar el wallpaper y la independencia de las demás capas.
- No existe una superficie independiente llamada «Borde exterior». Los ajustes de Frame corresponden al fondo general.

## Correspondencia con el código

La nomenclatura de producto y los identificadores internos pueden diferir.
Antes de modificar una opción, comprobar qué objeto dibuja realmente:

| Concepto | Puntos de partida para inspeccionar |
| --- | --- |
| Frame y wallpaper | `quickshell/SessionWindow.qml`, servicios de wallpaper y geometría en `quickshell/Motion/` |
| CardInicio | `quickshell/Widgets/CardBackdrop.qml`, `CardOutline.qml` y composición en `SessionWindow.qml` |
| Elementos | `quickshell/Modules/Home/HomeSurface.qml`, `HomeBoard.qml` y `Elements/ElementContent.qml` |
| Preferencias | `quickshell/Services/FrameSettings.js`, `Services/Settings/FramePreferences.qml` y `Modules/SystemCenter/FrameEditor.qml` |

Frame dibuja su color alrededor de CardInicio. Su opacidad y desenfoque se
aplican a esa región. El wallpaper permanece debajo de ambas superficies.
El Frame conserva la misma configuración en todas las pantallas. El arte
enfocado de Biblioteca se limita al área de contenido.
CardInicio comienza en vidrio con opacidad y desenfoque a cero y Xray activo.
Los elementos conservan sus propios materiales. No aplicar opacidad al árbol
completo de la shell. Las preferencias
antiguas de borde exterior se ignoran al normalizar los datos guardados.

## Configuración

Configuración utiliza el Frame compartido y dos superficies de tipo Elemento.
El título se conecta al contorno del Frame y el pie conserva la navegación con
B. La pantalla no necesita un botón Cerrar ni un panel CardInicio.

| Superficie | Tipo en código | Ajustes visibles |
| --- | --- | --- |
| Navegación lateral | `settings-nav` | Configuración · Navegación |
| Contenido de la sección | `settings-content` | Configuración · Contenido |
| Filas de ajustes | `settings-row` | Configuración · Fila de ajuste |

Las dos primeras tarjetas dejan espacios donde se ve el wallpaper. Sus
materiales se resuelven con las preferencias de Elementos. Cada tipo admite
color, material, opacidad, Xray y desenfoque propios desde **Configuración →
Apariencia → Superficies y vidrio**. Cambiar CardInicio afecta al panel de
Inicio y no debe cambiar estas tarjetas. El color global de Elementos se
almacena con el nombre interno `cardTone`, distinto de `frameTone`.

En `Modules/SystemCenter/SystemCenter.qml` se colocan las dos
`SurfaceCard`. `SettingsCardSurface.qml` aplica el mismo material a las
filas de acción e interruptor. Los tipos editables están en
`Services/AppSurfaces.js`. `Services/SurfaceColors.js` resuelve los ajustes
generales de Elementos y las sobrescrituras por tipo y por instancia. Para
conservar el wallpaper entre tarjetas, `SessionWindow.qml` omite
`CardBackdrop` y `CardOutline` de Inicio mientras Configuración está activa.
El contorno exterior sigue a cargo de `FrameSurface`.

Al añadir otra tarjeta a una VApp, registrar su tipo en `AppSurfaces.js`,
usar `SurfaceCard` y pasar las preferencias y las fuentes de fondo. Xray
muestrea el wallpaper y evita incluir otras tarjetas en la muestra. Comprobar
los cambios de material en Superficies y vidrio y probar con un wallpaper
visible, tanto al abrir la pantalla como al volver a Inicio. Las pruebas de
`tests/frame.test.cjs` cubren la herencia y las sobrescrituras.

La captura original conserva sus anotaciones históricas. La guía y los diagramas
actualizados reflejan la corrección posterior del propietario.

## Extender la guía a otras pantallas

Para cada pantalla nueva o revisada:

1. Guardar una captura anotada proporcionada por el propietario en
   `docs/interfaz/referencias/` cuando esté disponible.
2. Crear un diagrama accesible en `docs/interfaz/imagenes/` con nombres,
   límites y relaciones de las superficies. Incluir texto alternativo.
3. Registrar los nombres acordados, ejemplos y qué ajustes afectan a cada
   superficie. Separar la intención visual del comportamiento implementado.
4. Vincular los componentes QML y las preferencias reales. Marcar las
   discrepancias y los nombres pendientes de acordar.
5. Añadir la sección de la pantalla a esta guía. No asumir que una pantalla
   tiene un panel equivalente a CardInicio sin comprobar su composición.

Biblioteca, centro de control, bloqueo y overlay quedan por
documentar con sus propias referencias y nombres acordados.
