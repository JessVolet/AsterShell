# Aster Shell — Módulo de Audio Reactivo (Visualizador de Bordes)

## 1. Objetivo
Dotar de pulso en tiempo real al reproductor de música (y opcionalmente a la isla o a **AquaSimu**) haciendo que los bordes reaccionen al ritmo del audio, **cuidando al máximo el rendimiento y la batería de la Retroid Pocket 5**.

---

## 2. Arquitectura: Servicio Global Ligero
En lugar de que cada widget analice el audio por su cuenta, existe un único servicio global (`AudioPulseService`) al que los componentes visibles pueden suscribirse.

### Reglas de Optimización Estricta
1. **Muestreo Mínimo (20–30 Hz):**
   * No ejecutar análisis FFT pesados de 64 o 128 bandas.
   * Extraer únicamente **3 valores normalizados (`0.0` a `1.0`)**:
     * `bass` (graves / golpe rítmico — principal motor del pulso).
     * `mid` (voces e instrumentos).
     * `high` (brillo / agudos).
   * Alternativa ultra ligera: un solo valor de amplitud **RMS**.
2. **Interpolación en UI (60fps):**
   * El servicio emite datos a 20–30 Hz; la capa visual interpola suavemente hacia el valor objetivo (*smoothing* / *lerp* con ataque rápido y caída suave) para lograr 60fps fluidos con mínimo consumo de CPU.
3. **Renderizado Aislado en GPU (Cero *Re-layouts*):**
   * **Nunca** disparar reconstrucciones del árbol de UI ni cambios de tamaño de layout con el audio.
   * Pasar los 3 valores directamente como parámetros (*uniforms*) a un **Shader ligero** o a una capa de dibujo/canvas aislada que module:
     * Brillo o intensidad del borde del reproductor.
     * Deformación orgánica sutil del contorno o halo luminoso (*glow*) con los colores extraídos de la carátula.

---

## 3. Apagado Automático (*Lifecycle Gating*)
Para garantizar **0% de consumo en segundo plano**, el servicio debe pausar y liberar el capturador de audio inmediatamente si ocurre cualquiera de estas condiciones:

* La música está en pausa o el volumen/señal es silencio durante más de `1.5s`.
* La pantalla se apaga o el dispositivo entra en suspensión.
* El usuario lanza un juego (el shell pasa a segundo plano).
* Ningún widget suscrito (reproductor / isla) está actualmente visible en pantalla.