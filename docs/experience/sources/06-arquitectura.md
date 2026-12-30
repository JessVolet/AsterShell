# Aster Shell — Arquitectura Modular y Composición

## 1. Filosofía: Componer en lugar de repetir
Para evitar código monolítico difícil de mantener, **Aster Shell** separa estrictamente **los datos visuales**, **la estructura**, **el comportamiento físico** y **la pantalla**. Ningún widget o pantalla debe reescribir animaciones, lógica de foco o estilos base desde cero.

---

## 2. Las 6 Capas del Sistema (Atomic Design + Modificadores)

| Capa | Nombre Técnico | Rol en Aster Shell | Ejemplo |
| :--- | :--- | :--- | :--- |
| **1. Propiedades** | **Design Tokens & Props** | Valores globales de estilo y física (`springs`, radios, colores, espaciados). | `spring.spatial`, `radius.pill`, `wave.amplitude` |
| **2. Elementos** | **Primitivas (Átomos)** | Piezas mínimas indivisibles. Solo reciben *props* y se dibujan; no conocen el contexto. | `AsterTrack`, `AsterSurface`, `AsterIcon`, `AsterText` |
| **3. Efectos / Física** | **Modificadores (Behaviors)** | Capas enchufables que añaden forma, animación, foco o audio reactivo a cualquier primitiva. | `withSpringPress`, `withFocusRing`, `withWaveEffect`, `withAudioGlow` |
| **4. Componentes** | **Moléculas** | Unión de 2 o 3 primitivas + modificadores para resolver una interacción específica. | `AsterWaveSlider`, `AsterSwitch`, `AsterSegmentedControl`, `OrganicCover` |
| **5. Widgets** | **Organismos** | Bloques funcionales completos conectados a datos reales del sistema. | `MediaPlayerWidget`, `BatteryCard`, `QuickSettingsPanel`, `DynamicIsland` |
| **6. Pantallas** | **Vistas (Templates)** | Solo definen el *layout* (ubicación de widgets) y el flujo de navegación. | `HomeScreen`, `LockScreen`, `SettingsScreen`, `LibraryScreen` |

---

## 3. Ejemplo de Composición: De la Barra al Reproductor
Así fluye un elemento real a través de las capas sin duplicar código:

1. **Tokens:** Se definen `wave.amplitude`, `wave.speed`, `thumb.gap` y `spring.spatial`.
2. **Primitiva:** `AsterTrack` dibuja una pista base con `width`, `height` y `progress (0..1)`.
3. **Modificador:** `WaveEffect` envuelve a `AsterTrack` y deforma el tramo completado cuando `isActive = true`, aplanándolo a `0` al pausar.
4. **Componente:** `AsterWaveSlider` ensambla `AsterTrack` + `WaveEffect` + `AsterThumb` + `FocusBehavior` (soporte D-pad y táctil).
5. **Widget:** `MediaPlayerWidget` instancia `AsterWaveSlider`, `OrganicCover` y `MediaControls`, y conecta su contenedor al modificador `withAudioGlow`.

> **Resultado:** El mismo `AsterWaveSlider` se reutiliza para música, volumen, brillo o carga de batería cambiando únicamente sus *props*.

---

## 4. Estructura de Carpetas Recomendada

```text
aster-shell/
├── core/
│   ├── tokens/          # Colores, tipografía, radios, constantes de springs y háptica
│   ├── input/           # Gestión dual Control (RP5) ↔ Táctil y Foco Fantasma
│   └── services/        # AudioPulseService, AquaSimuEngine, estado del sistema
├── ui/
│   ├── primitives/      # AsterSurface, AsterTrack, AsterIcon, AsterText
│   ├── modifiers/       # SpringPress, FocusRing, WaveEffect, OrganicMask, AudioGlow
│   ├── components/      # AsterSwitch, AsterWaveSlider, AsterSegmented, AsterColorSwatch
│   └── widgets/         # MediaPlayer, DynamicIsland, BatteryCard, HeroPreview
└── screens/             # Home, Library, Lockscreen, Settings (solo layout y navegación)
```

---

## 5. Reglas de Oro para Mantener y Depurar sin Malabares

1. **Un solo lugar por responsabilidad:**
   * ¿Falla la onda? El bug está en `ui/modifiers/WaveEffect`.
   * ¿Falla el salto del mando en la RP5? El bug está en `core/input/` o `FocusRing`.
   * ¿Se siente muy lento el rebote? Se ajusta una sola constante en `core/tokens/springs`.
2. **Cero valores mágicos (*hardcoded*) en pantallas:** Ninguna pantalla debe declarar colores hexadecimales, tiempos en milisegundos ni radios a mano; todo se consume desde `core/tokens/`.
3. **Componentes "tontos", Widgets "conectados":** Las primitivas y componentes nunca leen directamente servicios del sistema (como Spotify o batería); siempre reciben datos por *props* y emiten eventos (`onChange`, `onPress`). Así son 100% reutilizables y fáciles de probar.
4. **Ciclo de vida automático en modificadores:** Todo modificador animado (`WaveEffect`, `AudioGlow`, rotación de `OrganicCover`) debe escuchar el estado de visibilidad para pausarse automáticamente cuando sale de pantalla o se abre un juego.