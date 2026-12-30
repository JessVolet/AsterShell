# Aster Shell — Aplicación por Pantallas y Checklist de Calidad

Al aplicar los 4 documentos anteriores como base del sistema, las pantallas actuales se corrigen por **efecto dominó** y las futuras apps nacen con la misma calidad.

---

## 1. Reproductor de Música (Widget y Vista Expandida)
* **Carátula:** Forma orgánica (*cookie/scalloped*) girando lento al reproducir; *morph* a cuadrado redondeado al pausar.
* **Línea de tiempo:** Componente `AsterWaveBar` con *gap* alrededor del *thumb* vertical y aplanado suave en pausa/arrastre.
* **Controles:** Botones con contenedor tonal propio que cambian de radio de esquina al presionarse.
* **Borde vivo:** Suscrito a `AudioPulseService` para emitir un brillo/pulso sutil al ritmo de la música.

## 2. Lockscreen (Pantalla de Bloqueo)
* **Continuidad real:** Tocar la píldora de música o de estado expande esa misma píldora con un *spring* espacial en lugar de abrir una caja separada debajo.
* **Profundidad:** Reloj y notificaciones integrados con el fondo mediante capas translúcidas y contraste limpio.
* **Desbloqueo físico:** Gesto de arrastre hacia arriba (táctil) o combinación de botones con respuesta elástica y pulso en **AquaSimu**.

## 3. Configuración (Ajustes del Sistema)
* **Barra lateral (Sidebar):** Cada categoría incluye **ícono en contenedor tonal + título + subtítulo breve** (2–3 palabras) para escaneo instantáneo.
* **Pestaña General:** Reemplazar la lista redundante por un **resumen visual rápido** (estado del sistema, perfil de energía, volumen y acceso directo al tema).
* **Apariencia:** Encabezado `AsterHeroPreview` mostrando el wallpaper actual en vivo, `AsterColorSwatch` para temas y `AsterSwitch` para opciones binarias.
* **Agrupación:** Dividir ajustes en tarjetas con subtítulos claros (*Estilo*, *Movimiento*, *Audio*, *Energía*).

## 4. Inicio y Biblioteca
* **Navegación:** Foco deslizante con inercia entre tarjetas del *bento grid* y transiciones direccionales con `L1/R1`.
* **Modo Edición:** Tarjetas con flotación sutil y rebote elástico al reordenar o redimensionar.
* **Biblioteca:** Entrada escalonada (*stagger*) al cambiar de consola y *parallax* sutil en el banner de fondo.

---

## 5. Checklist Rápido para Nuevas Apps y Widgets
Antes de dar por terminada cualquier pantalla nueva en Aster Shell, verifica:
- [ ] ¿Se puede navegar al 100% tanto con el mando de la RP5 como con el dedo?
- [ ] ¿Usa el foco deslizante global y los *springs* oficiales (sin *fades* secos)?
- [ ] ¿Las opciones usan switches, controles segmentados, *swatches* o previews en vez de texto plano?
- [ ] ¿Los elementos activos muestran compresión al presionarse y háptica sutil?
- [ ] ¿Si usa animaciones continuas o audio, se apaga por completo al salir de pantalla o abrir un juego?