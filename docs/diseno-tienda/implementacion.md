# Tienda de software

Las referencias visuales están en `referencias/`. La tienda se aloja en el Frame
de Aster. Las cuatro pestañas viven en la cabecera y el footer muestra las
acciones disponibles. No se reserva espacio para una barra lateral.

## Pantallas

- **Explorar** presenta una selección editorial manual, recomendaciones y
  categorías de búsqueda. Si un destacado aún no existe en el catálogo local,
  abre una búsqueda por nombre.
- **Instaladas** permite buscar, ordenar por nombre u origen y filtrar por
  remoto. A abre la ficha y Y muestra las opciones.
- **Actualizaciones** separa las aplicaciones y el sistema Atomic. La consulta
  del sistema y la preparación requieren acciones explícitas.
- **Descargas** muestra el estado del supervisor y permite cancelar cuando el
  proveedor lo admite.
- **Ficha** centra el icono y las acciones junto a la galería. Al desplazarse,
  ambas columnas reducen su altura para mostrar descripción, valoración,
  permisos, origen y comentarios. LB/RB cambian capturas. B vuelve.

## Movimiento y superficies

Se reutilizan las transiciones de página, las esquinas de foco y las superficies
configurables. La onda de actividad es indeterminada mientras el supervisor
solo entregue estados. El movimiento reducido desactiva las transiciones y
la animación de la onda.

## Datos y límites

Flatpak proporciona los paquetes y sus remotos. El supervisor consulta la caché
AppStream local para descripciones y capturas HTTPS. La selección editorial
incluye nombres y resúmenes locales, pero la instalación exige un resultado
del proveedor. Las categorías son búsquedas orientativas.

El supervisor ejecuta una operación a la vez y conserva las solicitudes
pendientes en orden de llegada. Descargas separa la operación activa, la cola
y el historial de los últimos 30 días. Las solicitudes en cola se pueden
cancelar. Si el supervisor se reinicia, las operaciones pendientes quedan
como desconocidas hasta que se compruebe el proveedor y se soliciten de nuevo.

El proveedor todavía no comunica bytes, velocidad, porcentaje ni pausa.
La interfaz muestra actividad indeterminada mientras se ejecuta.
Las escrituras permanecen deshabilitadas en sesiones aisladas. Las operaciones
Atomic dependen del proveedor y permisos del sistema.

Los permisos proceden del manifiesto Flatpak instalado o de su caché remota.
Las valoraciones y comentarios son locales al usuario de Aster; no se publican
ni representan una puntuación comunitaria. La tienda actual gestiona Flatpak.

## Navegación

Cruceta para navegar, A para activar y B para volver. LB/RB cambian pestaña
o captura. X abre la búsqueda en Instaladas y Y abre las opciones contextuales.
El foco queda dentro del contenido o del diálogo de confirmación.
