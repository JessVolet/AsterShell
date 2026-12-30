# Plan de aplicación de los seis documentos

Plan incremental. Cada corte deja una ruta utilizable y conserva la navegación actual. Las copias originales y la auditoría están en este directorio. Antes de implementar, capturar una referencia visual en Niri aislado y medir la RP5 real. Los cambios de cada corte se comparan con esa referencia y con `AGENTS.md`.

## 0. Contratos y referencia

Documentos 01, 05 y 06. Registrar rutas completas de Inicio, Biblioteca, Ajustes, isla, reproductor, bloqueo y overlay. Medir entrada con mando y tacto en RP5, tamaños táctiles, tiempos de cuadro y consumo con pantalla visible, juego abierto y suspensión. Definir qué pantalla/ventana posee cada transición y qué datos se inyectan. Cierre cuando haya capturas, mediciones y matriz de navegación reproducibles.

## 1. Base compartida de propiedades y física

Documentos 01, 02 y 06. Ampliar `DesignTokens.js` y el puente de tema con radios, espaciado, amplitud de onda, tiempos y perfiles de resorte. Adaptar o consumir `DCommon/Common/SpringMotion.qml` y `PressBounce.qml` mediante pequeñas piezas compartidas en `quickshell/Motion/` y `Widgets/`. Unificar movimiento reducido. Probar un botón, tarjeta, foco y expansión en claro, oscuro y AMOLED a dos escalas. Cierre cuando los cuatro ejemplos respondan igual a mando y tacto y no definan tiempos locales.

## 2. Entrada, foco y transiciones

Documentos 01, 02 y 05. Centralizar el último dispositivo activo y L1/R1 en `Services/Input/`. Añadir foco flotante con geometría y retorno de foco en el ámbito de cada ventana. Desvanecerlo tras toque y recuperarlo tras mando. Añadir presión compartida y transformaciones entre origen y destino dentro de una superficie. Integrar primero Inicio → Biblioteca → ficha → Inicio y después isla/reproductor/bloqueo. Cierre con navegación completa por mando, tacto, teclado y ratón, sin pérdida de foco. No afirmar continuidad entre ventanas Wayland hasta verla en Niri y RP5.

## 3. Primitivas, formas y controles

Documentos 03 y 06. Separar pista, thumb, superficie, icono y texto de sus efectos. Construir onda y gap con pausa de animación al salir de pantalla. Adaptar controles DCommon cuando satisfagan tema, foco y entradas; crear wrappers propios de switch, segmentado, slider, swatch y hero preview cuando falte el comportamiento. Actualizar reproductor y una sección de Ajustes como pilotos. Cierre con galería de estados activo, inactivo, foco, arrastre, sin servicio y movimiento reducido. Validar arte vertical, horizontal y cuadrado sin deformación.

## 4. Integración en pantallas

Documento 05, apoyado en 01–03 y 06. Aplicar primero Ajustes y reproductor; después bloqueo, Inicio y Biblioteca. En Biblioteca mantener plataformas horizontales y lista vertical de juegos. Añadir stagger y parallax medidos, preservando proporción del arte. En Inicio, reutilizar el foco y física al mover/redimensionar. En bloqueo, resolver expansión de píldoras y desbloqueo. Cierre por pantalla con recorrido de entrada, vuelta, servicio desconectado, tema, escala y coste de render. No sustituir un flujo funcional por una maqueta.

## 5. Audio reactivo opcional

Documento 04, una vez estable el reproductor. Investigar captura autorizada del audio de salida en Astra OS/PipeWire. Prototipar un servicio único de RMS o tres bandas a 20–30 Hz. Suscriptores visibles reciben valores y suavizan sólo la capa de efecto, sin cambiar layout ni texto. Apagar y liberar captura al pausar, silencio prolongado, pantalla apagada, juego abierto o sin suscriptores visibles. Cierre con prueba de CPU, energía, cuadros y ausencia de captura en segundo plano en RP5. Si la captura del sistema no está disponible, conservar la UI sin reacción de audio.

## 6. Háptica y AquaSimu

Documentos 01 y 02. Comprobar API real de vibración de RP5 y coste de simulación antes de integrar. Emitir eventos de foco, confirmación y límite desde el router, con intensidad y opción de desactivar. Añadir AquaSimu como capa de fondo que deja de actualizarse en juego, bloqueo profundo o fuera de pantalla. Cierre con latencia y consumo medidos. Desactivar por defecto cualquier efecto que no alcance el presupuesto acordado en dispositivo.

## Verificación continua

- Ejecutar pruebas de geometría y contratos JS/Go/QML para cada pieza compartida modificada. Seguir los comandos existentes de `AGENTS.md`.
- Comparar a 720p, 1080p y RP5, con tema claro, oscuro y AMOLED, fondos claros y complejos, escala grande y movimiento reducido.
- Revisar que arte y texto mantengan nitidez, que ningún elemento tape controles, y que las zonas táctiles cumplan 48 dp cuando correspondan.
- Medir p95 de tiempo de cuadro, uso de CPU y consumo antes de activar efectos continuos. Un objetivo de 60 fps sólo se marca cumplido con mediciones en dispositivo.
- Actualizar [auditoria.md](auditoria.md) tras cada corte con evidencia y estado observado.
