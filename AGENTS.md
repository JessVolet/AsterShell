# AsterShell

## Regla de arte

Jamás deformar imágenes, portadas, banners, fondos ni ilustraciones.
Conservar siempre su relación de aspecto, también durante animaciones.

- Usar escala uniforme en ambos ejes.
- Usar ajuste proporcional para mostrar el arte completo y recorte proporcional para llenar una superficie.
- Si el espacio no coincide, recortar o dejar margen. Nunca estirar para rellenar.
- Mantener la proporción al generar miniaturas y versiones desenfocadas.
- Comprobar la proporción con imágenes horizontales, verticales y cuadradas al modificar un renderizador de arte.

## Reglas para elementos y pantallas nuevas

- Reutilizar los componentes de `quickshell/Widgets/` y los servicios de `quickshell/Services/`. Registrar widgets en `ElementRegistry.js` o `CustomElements.js` y heredar de `ElementContent`.
- Obtener colores de los roles del tema activo. Usar parejas de fondo y texto correspondientes, también en estados seleccionados, deshabilitados y de foco. Comprobar los modos claro, oscuro y AMOLED.
- Mantener texto, iconos vectoriales y controles en la escena de Qt Quick. Evitar `layer.enabled`, capturas y efectos sobre subárboles con texto, porque se rasterizan antes del escalado.
- Si una superficie usa Canvas, calcular su resolución con el DPR y la escala de la escena. Repintar al cambiar la escala, el tamaño y los datos. Mantener las coordenadas de dibujo y las zonas de interacción en las mismas unidades.
- Usar capas para arte o máscaras cuando sean necesarias. Dimensionar las texturas a la resolución de salida. Mantener texto legible sobre fondos variables mediante superficies del tema con suficiente contraste.
- Adaptar fuentes, márgenes, iconos y contenido al espacio disponible. Elidir texto largo o reorganizarlo antes de permitir solapamientos. Verificar tamaños pequeños y grandes.
- Conservar la continuidad de las muescas y del frame. Evitar bordes duplicados y superficies superpuestas sin función. Respetar las preferencias de movimiento reducido.
- Cada acción debe abrir el destino que anuncia. Un reproductor abre sus controles de reproducción, los ajustes de audio abren la configuración y el centro de control abre sus ajustes rápidos.
- Proporcionar interacción con ratón, tacto, teclado y mando. Incluir foco visible, acción de volver y estados vacíos o servicios desconectados. Evitar controles ficticios para servicios reales.
- Mantener los datos en sus adaptadores y las vistas reutilizables. Añadir pruebas de geometría o comportamiento cuando cambien contratos compartidos.

## Verificación

Ejecutar `node --test tests/*.test.cjs` y `qmllint-qt6` sobre los QML modificados. Cuando sea posible, comprobar visualmente en Niri a distintas escalas y con fondos claros y oscuros. Indicar qué comprobaciones visuales quedaron pendientes.
