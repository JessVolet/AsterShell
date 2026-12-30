# Aster Shell — Sistema de Movimiento, Física y Sensación

## 1. Filosofía de Movimiento
En una consola, el movimiento es el principal indicador de vida. Se prohíben las curvas lineales y los *crossfades* planos. Toda transición debe tener **peso, dirección e inercia**.

---

## 2. Dos Familias de Resortes (*Springs*)
Centralizar todas las animaciones en dos perfiles globales garantiza coherencia automática en todo el sistema:

### A. Resortes Espaciales (Movimiento, Escala y *Morphing*)
* **Uso:** Desplazamiento del foco, expansión de la isla, apertura de tarjetas, cambio de páginas o pestañas, reacomodo en modo edición.
* **Comportamiento:** Rápido al inicio con un **ligero rebote elástico** (*damping* medio-bajo) que transmite sensación táctil y juguetona.

### B. Resortes de Efectos (Color, Opacidad y *Blur*)
* **Uso:** Encender/apagar switches, resaltar íconos, aparecer/desaparecer texto secundario o desenfoque de fondo.
* **Comportamiento:** Rápido y limpio, con **cero rebote** (*damping* crítico).

---

## 3. El Foco con Inercia (Protagonista en Modo Mando)
En lugar de encender y apagar bordes estáticos en cada tarjeta:
* El indicador de foco es un **elemento flotante global** que interpola su posición (`x, y`), tamaño (`width, height`) y radio de esquina hacia la tarjeta destino usando un *spring* espacial.
* La tarjeta enfocada responde elevándose ligeramente (`scale: 1.03`) y mostrando un brillo sutil en el borde (ideal para la pantalla OLED de la RP5).

---

## 4. Continuidad Espacial (Transformaciones)
* **Píldora → Panel:** En el *Lockscreen* y la barra superior, tocar la píldora de música o de estado estira ese mismo contenedor hasta convertirlo en el reproductor o en los *Ajustes rápidos*, sin ventanas separadas flotando encima.
* **Tarjeta → Pantalla Completa:** Al abrir un juego desde *Inicio* o *Biblioteca*, la tarjeta se expande hacia la vista completa.
* **Listas con Ritmo (*Stagger*):** Al cambiar de plataforma en la biblioteca, los elementos entran con un ligero desfase escalonado y un suave *parallax* en el banner de fondo.

---

## 5. Micro-interacciones, Háptica y AquaSimu
* **Compresión Universal:** Todo botón o tarjeta se comprime ligeramente (`scale: 0.96`) al presionarlo con el dedo o con el botón `A`, y cambia suavemente su radio de esquina (ej. de círculo a cuadrado redondeado).
* **Háptica Sincronizada:**
  * *Tick* ultra corto al mover el foco entre elementos.
  * Impulso medio al activar un switch o confirmar una acción.
  * Tope suave al llegar al límite de una lista o slider.
* **AquaSimu como Pegamento Sensorial:** La simulación de agua reacciona sutilmente a eventos globales (cambio de pestaña con `L1/R1`, toque en el fondo, inicio de reproducción musical) para conectar toda la interfaz al mismo mundo físico.