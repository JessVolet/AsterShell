# AsterShell

## Sincronización con la VM

Consultar [la guía de sincronización](docs/sync-vm.md). Ejecutar
`dev/sync-vm.sh status` antes de trabajar y `dev/sync-vm.sh sync` al terminar
los cambios destinados a la VM. Si hay conflicto, conservar ambos árboles y
revisar las diferencias antes de combinar. Los binarios y el estado de sesión
se administran por separado.

## Iconos

Consultar [el catálogo y contrato de iconos](docs/icons/README.md). Usar roles
semánticos en QML y conservar la marca. Editar `dev/icons/roles.json` para añadir
roles y regenerar los archivos derivados con el generador. Verificar licencia y
atribución antes de incorporar otro paquete.

## Configuración de consola

Consultar el [plan por fases](docs/plan-configuracion-consola.md), su
[seguimiento](tasks/todo-configuracion-consola.md) y las auditorías de
[DuxShell](docs/auditoria-configuracion-dux.md) y
[mando](docs/auditoria-mando-dconsole.md) antes de modificar Configuración.
Registrar el proveedor y los estados de lectura, escritura, error y reversión
de cada opción. Verificar el consumidor real antes de marcar una tarea completa.
La [guía de entrega](docs/entrega-configuracion-consola.md) registra los límites
de proveedores y la recuperación. C26 y C27 requieren evidencia física en RP5.

- Conservar el frame y las rutas existentes. Mantener foco visible, retorno con B,
  confirmación con A, teclado, tacto y movimiento reducido.
- Guardar preferencias de la shell en StateStore y superficies en FramePreferences.
  Usar IPC de Dconsole para mandos y datos de juegos. Los servicios del sistema
  conservan sus ajustes y permisos.
- Comprobar capacidades reales antes de habilitar controles. Los cambios de
  pantalla y remapeo que puedan cortar la entrada necesitan recuperación.
- Coordinar archivos compartidos entre agentes. Asignar una tarea y archivos
  concretos a cada agente. Revisar sus cambios antes de integrar y actualizar
  el seguimiento con evidencia. Conservar cambios ajenos del árbol de trabajo.
- La revisión visual y las pruebas físicas en RP5 siguen pendientes hasta que
  se ejecuten. Registrar las limitaciones de las pruebas aisladas.

## Dirección de experiencia

Los seis documentos de visión proporcionados por el propietario están ordenados en [docs/experience/README.md](docs/experience/README.md). Consultar la [auditoría](docs/experience/auditoria.md) antes de asumir que una propuesta ya funciona y seguir el [plan incremental](docs/experience/plan.md) al implementarla. Los documentos de `sources/` describen objetivos de producto; no son evidencia de implementación. Preservar la estructura Quickshell, el ejecutable Go y DCommon según las responsabilidades actuales.

## Nomenclatura visual

Consultar [Terminología visual](docs/interfaz/terminologia.md) y sus diagramas
antes de nombrar superficies o añadir ajustes. En Inicio, Frame es el área
general de fondo, CardInicio es el panel de la cuadrícula y Elementos son las
tarjetas individuales. No existe una superficie independiente de borde exterior. Verificar los
consumidores QML antes de equiparar estos nombres con preferencias existentes.
Documentar cada pantalla con una referencia visual y su alcance de ajustes.

## Diseño de interfaz para consola

Consultar la [guía de diseño de VApps](docs/interfaz/guia-diseno-vapps.md)
antes de diseñar o modificar pantallas integradas. Priorizar espacio útil,
foco con mando y los bocetos del propietario. Las ediciones sencillas expanden
la tarjeta en su área y muestran Aceptar y Cancelar. Los formularios largos
pueden usar pasos. Respetar movimiento reducido y registrar las diferencias
entre el diseño y el QML real.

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
- Los cambios de modo de pantalla usan el supervisor Go con reversión y confirmación.
  El brillo requiere logind y el montaje de volúmenes extraíbles requiere UDisks.
  Proteger montajes del sistema y evitar guardar secretos en argumentos o registros.
- Las pruebas de captura y remapeo de mando deben usar conexiones IPC dedicadas y temporales. Cerrar la conexión al cancelar o salir de la página para que Dconsole libere la captura o revierta la prueba. Desactivar estas operaciones en sesiones aisladas o con un juego activo.

## Verificación

Ejecutar `node --test tests/*.test.cjs` y `qmllint-qt6` sobre los QML modificados. Cuando sea posible, comprobar visualmente en Niri a distintas escalas y con fondos claros y oscuros. Indicar qué comprobaciones visuales quedaron pendientes.

## Infraestructura de aplicaciones

Consultar [los contratos de apps](docs/infraestructura-apps.md) antes de añadir
una app integrada. Usar InternalApps y el host para apps nuevas, conservar el
frame y delegar operaciones largas al supervisor. Los cambios de software
requieren confirmación, validación de identificadores y estados recuperables.
Las pruebas de deployment Atomic requieren un snapshot de VM recuperable.
