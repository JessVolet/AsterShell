# Diseño de VApps

## Probar los mockups

Abrir [mockups.html](mockups.html) en un navegador. El archivo [paisaje.svg](paisaje.svg) debe permanecer en la misma carpeta. No se necesita servidor, conexión ni VM.

- **Reloj** muestra el Frame compartido y el título conectado. La columna izquierda reúne hora y fecha arriba, esfera y cronómetro debajo. La columna derecha contiene las alarmas editables y sus días. La hora proviene del navegador. El reloj analógico es vectorial.
- **Componentes** presenta las piezas propuestas y permite explorar su foco.
- **Asistente** conserva una demostración de formulario largo por pasos. La edición habitual de alarmas se realiza en la columna derecha de Reloj.
- El icono de Inicio y el de Notas muestran cómo cambia la app dentro del mismo Frame. Las pestañas de Reloj cambian una sección de esa app.
- Usar ratón, Tab, flechas, Enter y Escape. Los botones de mando bajo la maqueta simulan dirección, A y B. En los campos de texto se conserva la edición normal del navegador.

El prototipo utiliza datos de ejemplo en memoria. Las alarmas y notas no se guardan al recargar y las alarmas no suenan. La navegación del navegador no sustituye las pruebas con mando real. El HTML es una referencia de diseño independiente de QML.

Consultar la [revisión técnica de Reloj](revision-reloj.md) para conocer el estado del Frame, las transiciones y el servicio de alarmas antes de implementar.

## Punto de partida

El proyecto ya cuenta con `Modules/InternalApps.js` para identificar apps de confianza, `InternalAppHost.qml` para cargar destinos alojados y `Common/PanelNavigation.qml` para transiciones y retorno de foco. El Frame vive en `SessionWindow.qml`. Reloj ya tiene una vista en `Modules/Clock/ClockApp.qml` y estado compartido en `Services/System/ClockService.qml`.

Los controles en `Widgets/` incluyen ActionChip, AsterSegmentedControl, AsterSwitch, Glyph, GlassSurface, FrameSurface y MovingFocus. DCommon incluye DAnalogClock. Antes de crear otra implementación, comprobar sus propiedades y su comportamiento con foco y temas. La propuesta busca reducir el código repetido que hoy aparece en cada vista.

## Modelo de composición propuesto

Los nombres siguientes son propuestas de API, sujetas a revisión al implementarlas.

| Pieza | Responsabilidad | Límites |
| --- | --- | --- |
| VAppHost | Cargar una app registrada, pasar servicios y conservar la ruta de retorno | No dibuja un Frame adicional ni ejecuta QML externo |
| AppHeader | Título conectado a la geometría del Frame, subtítulo opcional y acciones | El host es dueño de la geometría del Frame |
| AppTabs | Secciones internas de una app | No abre ni descarga otras apps |
| AppSwitcher | Elegir otra VApp registrada desde el host | Conserva o descarta estado según el ciclo de vida declarado |
| AppPage | Área de contenido adaptable con desplazamiento y foco inicial | No modifica el wallpaper ni las preferencias globales |
| Surface / Shape | Superficie con roles de color, radio y material semánticos | El vidrio afecta a su superficie y no al texto ni a todo el árbol |
| Presentation | Jerarquía de título, descripción, icono y estado | Respeta el tema activo y el contraste |
| FormFlow / FormStep | Pasos, validación, revisión, cancelación y resultado | La app aporta datos y operaciones; el formulario controla el recorrido |
| FocusScope | Orden de foco, retorno, activación y desplazamiento | Reutiliza el enrutador de mando y el foco existentes |

## Uso esperado

Una app declara su identidad y su ciclo de vida en InternalApps. El host entrega el contexto existente de tema y servicios. La vista compone una cabecera, pestañas opcionales y contenido. Una app sencilla puede usar solo título y página. Una app con varias secciones añade pestañas. Un formulario corto puede vivir en una página; un formulario largo toma el área de contenido completa mediante FormFlow.

Ejemplo conceptual de composición QML. Estos tipos aún no existen.

```qml
AppPage {
    header: AppHeader {
        title: "Reloj"
        actions: [ /* acción Nueva alarma */ ]
    }
    navigation: AppTabs {
        sections: ["Hora", "Alarmas"]
    }
    content: ClockContent { }
}
```

La app posee datos, validación de dominio y acciones. Los componentes reciben propiedades y emiten señales. El host controla cambios de app y retorno. Los servicios del sistema conservan la autoridad sobre operaciones y permisos.

## Reloj como referencia

- Hora utiliza texto digital, fecha y reloj analógico vectorial con contraste sobre superficies del tema. El tamaño de la esfera se adapta al espacio disponible.
- Cronómetro aparece junto a la esfera, debajo de la hora y la fecha. Conserva su estado mientras el servicio esté activo. Iniciar, pausar, vuelta y reiniciar son acciones explícitas.
- Alarmas ocupa la columna derecha con tarjetas de hora y días. Pulsar la hora activa o desactiva la alarma. Editar expande la tarjeta a toda la columna para modificar hora, repetición y estado. Aceptar guarda y Cancelar descarta el borrador. El servicio real determina persistencia, sonido y restricciones de suspensión.
- La maqueta ilustra la interacción. La implementación actual de alarmas diarias y sus límites se documentan en [infraestructura-apps.md](../infraestructura-apps.md).

## Prioridad de espacio en consola

Agrupar información relacionada en vertical y aprovechar el ancho disponible. La distribución de Reloj sigue el diseño del propietario que se conserva en [la referencia](referencias/reloj-diseno.png). Los colores de la maqueta usan los roles del tema de la shell. Evitar paneles grandes con una sola cifra y espacios reservados sin función. La esfera se adapta al ancho y las vueltas aparecen al usarlas. Alarmas conserva su propia pantalla. Para alarmas sencillas, la tarjeta se expande dentro de la columna derecha. Las demás se desplazan y desaparecen suavemente. El asistente por pasos queda disponible para formularios largos. Esta dirección queda registrada para los próximos mockups que aporte el propietario.

## Navegación con mando

- Cruceta mueve el foco entre destinos visibles y habilitados. A activa el destino. B vuelve un nivel o cancela el flujo.
- Al cambiar pestaña se conserva el foco en la pestaña hasta entrar al contenido. El host restaura el foco al cerrar una app.
- Los campos numéricos ofrecen controles incrementales con pasos definidos. La edición de texto necesita un modo explícito para teclado en pantalla y cancelación.
- Las listas desplazan el elemento enfocado al área visible. Evitar saltos al cambiar el contenido y respetar movimiento reducido.
- Al cancelar un asistente se descarta el borrador o se solicita confirmación si hay cambios relevantes. Al guardar se muestra el resultado del servicio y se vuelve a la sección de origen.

## Plan de implementación

1. **Inventario y contrato**. Revisar propiedades de los widgets existentes y de InternalAppHost. Definir tipos, señales, propiedad del estado y reglas de retorno. Añadir pruebas de geometría del título conectado y de carga/descarga.
2. **Estructura compartida**. Implementar AppHeader y AppPage sobre el Frame existente. Reutilizar superficies y tokens. Verificar título largo, tamaños pequeños, temas y fondos claros u oscuros.
3. **Navegación**. Incorporar AppTabs y el selector de VApps en el host. Integrar foco, retorno y desplazamiento con PanelNavigation y GamepadFocus. Probar cambios rápidos y destinos deshabilitados.
4. **Formularios**. Crear FormFlow y FormStep con validación por paso, revisión, cancelación y estados de guardado y error. Añadir controles numéricos aptos para mando. Probar pérdida de foco y errores recuperables.
5. **Migrar Reloj**. Reutilizar ClockService y evaluar DAnalogClock. Integrar Hora, Cronómetro y Alarmas con el contrato real del servicio. Mantener el estado al cerrar según su ciclo de vida.
6. **Validación local**. Ejecutar pruebas JS y QML existentes, añadir pruebas de navegación y recorrer las vistas con teclado en sesión aislada. Revisar escalas, contraste y movimiento reducido. Reservar la VM para operaciones de sistema que requieran ese entorno.
7. **Adopción gradual**. Migrar otra VApp cuando el contrato esté probado. Documentar ejemplos y retirar duplicados únicamente después de comprobar sus consumidores.

## Criterios de aceptación

Una VApp sencilla debe poder construir una pantalla con título, acción y contenido sin gestionar el Frame ni el enrutador global. Una VApp con pestañas conserva su identidad al cambiar sección. Un flujo largo muestra progreso y permite volver sin perder datos. Cada acción tiene foco visible y destino verificable. Las operaciones reales informan errores y no se ejecutan antes de confirmar cuando corresponde.

## Referencias visuales

![Reloj con título conectado al Frame y esfera analógica](vistas/clock.png)

![Catálogo de componentes compartidos](vistas/components.png)

![Asistente por pasos](vistas/wizard.png)

![Edición de alarma en su columna](vistas/edicion.png)

Los botones superiores Inicio, Reloj y Notas representan el cambio de VApp. Reloj reúne sus controles en una sola pantalla. La distribución de la barra superior es una propuesta visual y requiere revisar el espacio disponible junto a los indicadores reales de la shell.

La revisión de diseño prioriza la densidad útil para consola. Los mockups del propietario servirán como referencia para ajustar la distribución de cada VApp antes de implementarla en QML.
