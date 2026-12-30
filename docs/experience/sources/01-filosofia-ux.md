# Aster Shell — Filosofía y Pilares de Experiencia de Usuario (UX)

## 1. Visión del Sistema
**Aster Shell** es una interfaz de consola portátil inspirada en **Material 3 Expressive**, combinada con una isla dinámica, *frames* modulares y simulación de agua (**AquaSimu**). Su objetivo no es ser una app de escritorio adaptada a mando, sino un sistema operativo vivo con identidad propia.

### Hardware Objetivo: Retroid Pocket 5 (RP5)
* **Pantalla:** OLED 5.5" (16:9) — aprovecha negros profundos, alto contraste y acentos luminosos sutiles.
* **Control Híbrido (1.ª Versión):** Uso nativo y simultáneo de **controles físicos** (cruceta, sticks, botones `A/B/X/Y`, gatillos `L1/R1`) y **pantalla táctil**.
* **Rendimiento y Batería:** Todo efecto visual y físico debe mantener **60fps estables** sin drenar batería en segundo plano.

---

## 2. Los 5 Pilares de Aster Shell (Efecto Dominó)
En lugar de arreglar pantallas de forma aislada, toda vista o app futura debe heredar obligatoriamente estos cinco principios:

1. **Continuidad Espacial:** Nada "aparece" de la nada con cortes o *fades* secos. Todo panel, menú o reproductor expandido nace o hace *morph* desde el elemento que lo invocó.
2. **Capas, Luz y Atmósfera:** La interfaz conversa con el fondo en tres niveles claros:
   * *Nivel 0 (Fondo vivo):* Wallpaper + **AquaSimu**.
   * *Nivel 1 (Superficies en reposo):* Tarjetas y píldoras translúcidas/tonales con bordes suaves.
   * *Nivel 2 (Elemento activo):* El foco o toque activo gana elevación, escala (`1.03`) y acento luminoso.
3. **Semántica Visual (Mostrar antes que escribir):** Si un estado puede comunicarse con forma, color, ícono o vista previa, se evita el texto plano (ej. eliminar respuestas de texto `Sí / No` o listas repetitivas).
4. **Física y Respuesta Unificada (Mando ↔ Táctil):** Un solo sistema de resortes (*springs*), compresión táctil y háptica gobierna todos los componentes base.
5. **Lenguaje Orgánico y Reactivo:** Los widgets tienen pulso propio mediante formas naturales (*shapes*), ondas animadas (*waves*) y reacciones sutiles al audio del sistema.

---

## 3. Reglas de Dualidad: Control Físico ↔ Táctil
El cambio entre mando y tacto debe ser invisible e inmediato según el último *input* detectado:

* **Foco Fantasma:** Al tocar la pantalla, el indicador de foco del mando se desvanece suavemente (`150ms`) para limpiar la vista. Al pulsar la cruceta o mover el stick, el foco reaparece en el último elemento activo o el más cercano al centro.
* **Zonas de Toque = Cuadrícula Limpia:** Todo elemento interactivo debe tener una altura mínima de `48dp` para comodidad del pulgar, garantizando además saltos limpios con el D-pad.
* **Atajos Contextuales:** La isla o barra inferior muestra solo 2 o 3 acciones clave (`L1/R1`, `A`, `B`), atenuándose sutilmente durante el arrastre táctil.

| Acción | Control (RP5) | Táctil | Respuesta Visual Compartida |
| :--- | :--- | :--- | :--- |
| **Cambiar sección** | `L1` / `R1` | *Swipe* horizontal / toque en pestaña | Deslizamiento direccional con *spring* + pulso en AquaSimu |
| **Confirmar / Activar** | Botón `A` | Toque directo | Compresión de escala (`1.0 → 0.96`) + *morph* de esquinas |
| **Menú contextual** | Botón `X` / `Y` | Mantener presionado (*long press*) | Elevación de tarjeta (`1.04`) + desenfoque sutil del fondo |
| **Ajustar slider** | Cruceta `◀ / ▶` (con aceleración) | Arrastre directo | Onda/barra con inercia + vibración háptica suave |