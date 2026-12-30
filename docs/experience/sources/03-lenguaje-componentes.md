# Aster Shell — Lenguaje Orgánico y Componentes Base

## 1. Biblioteca de Formas Orgánicas (*Shapes*)
Para romper la monotonía de los rectángulos rígidos, el sistema incluye un set reutilizable de formas expresivas capaces de hacer *morph* entre estados:

* **Forma Festoneada (*Cookie / Scalloped*):** Ideal para carátulas de música, avatares y widgets destacados.
  * *En estado activo (reproduciendo):* Rota muy lentamente de forma continua.
  * *En pausa / reposo:* Detiene la rotación y hace *morph* suave hacia un cuadrado redondeado (*squircle*).
* **Píldoras Elásticas:** Contenedores de estado (batería, reloj, avisos) que ajustan su proporción y radio de esquina al expandirse o recibir foco.

---

## 2. Primitivas Vivas: `AsterWaveBar`
Un componente maestro reutilizable para cualquier barra de progreso o tiempo (música, carga de batería, descargas):

* **Onda Activa:** El segmento completado dibuja una onda senoidal suave en movimiento continuo.
* **Separación Limpia (*Gap*):** El *thumb* es una píldora vertical delgada con un pequeño espacio transparente (*gap*) a izquierda y derecha para evitar que la onda choque visualmente con la línea recta restante.
* **Transición de Amplitud:** Al pausar la música o mientras el usuario hace *scrubbing* (arrastre), la amplitud de la onda se aplana suavemente a `0` (línea recta) usando un *spring*, y vuelve a ondular al reanudar.

---

## 3. Controles Expresivos (Adiós al Texto Plano)
Todo formulario o panel de ajustes debe construirse únicamente con estos controles base:

* **`AsterSwitch`:** Interruptor táctil con ícono interno (palomita `✓` cuando está activo, `✕` cuando está inactivo) y cambio de tamaño del *thumb* al presionarse. Reemplaza por completo a los textos `Sí / No`.
* **`AsterSegmentedControl`:** Grupo conectado de opciones (ej. `Ahorro | Equilibrado | Rendimiento`) donde la opción activa cambia de forma, color tonal y muestra un *check*.
* **`AsterSlider`:** Barra gruesa de alto contraste con botones `−` / `+` en los extremos (útil tanto para tacto como para ajustes precisos con mando).
* **`AsterColorSwatch`:** Muestras visuales circulares o paletas de color reales en lugar de botones de texto con nombres de colores.
* **`AsterHeroPreview`:** Tarjeta visual en la parte superior de secciones clave (ej. vista previa real del wallpaper, disposición de widgets o playground interactivo de animaciones).