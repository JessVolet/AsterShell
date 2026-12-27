# Migración con Dux

Plan y criterios en [docs/plan-refactorizacion-dux.md](../docs/plan-refactorizacion-dux.md).
Inventario en [docs/dux-port-map.md](../docs/dux-port-map.md).

## Implementación

- [x] Inventario de módulos y revisión fijada de DCommon.
- [x] Aislar el trabajo en la rama `refactor/dux-migration`, basada en `c737578`.
- [x] Puente de tema, controles compartidos y galería de DCommon.
- [x] Separación de navegación, acciones, entrada y coordinación de captura.
- [x] Inicio con páginas, lienzo infinito, edición y persistencia.
- [x] Biblioteca con listas DCommon, ficha, acciones y arte proporcional.
- [x] Centro del sistema, calendario, formularios, medios y estado.
- [x] Overlay y bloqueo separados de la superficie principal.
- [x] Pruebas automatizadas JS, Python, Go y QML. Actualización y rollback en repositorios temporales.
- [x] Arranque e IPC comprobados en Niri aislado.

## Validación pendiente

- [x] Fijar y comparar DuxShellStarter y sus dependencias. Integrar shellapp, IPC y UI embebida.
- [x] Comparar Inicio y Biblioteca a 720p y 1080p con los tres modos mediante renderizado Qt fuera de pantalla. Se corrigió una portada invisible en el backend de software y se añadió una prueba de píxeles.
- [x] Comparar Inicio, Biblioteca y overlay en Niri virtual a 720p y 1080p en AMOLED, Oscuro y Claro. El verificador reproducible está en `dev/visual-check/run.sh`.
- [x] Compilar el runtime Qt nativo fijado y ejecutar el supervisor con la biblioteca embebida. Se usaron dependencias de desarrollo temporales.
- [x] Confirmar la adquisición del bloqueo Wayland en Niri aislado con `ASTER_VISUAL_QUICK=1 ASTER_VISUAL_LOCK_TEST=1 ./dev/visual-check/run.sh`.
- [x] Verificar gestos virtuales y recorte proporcional horizontal, vertical y cuadrado con `make quick-test`.
- [x] Verificar indexación de ROM, favoritos, ficha y lanzamiento con Dconsole real en una caja aislada.
- [x] Verificar consulta, ejecución y cancelación de tareas con Dconsole real en una caja aislada.
- [x] Repetir la matriz visual tras separar los paneles, incluida escala al 140 % y bloqueo Wayland aislado.
- [x] Verificar inhibidor y señales de suspensión/reanudación mediante D-Bus privado.
- [x] Verificar aceptación y rechazo de PAM con políticas privadas mediante `tests/pam_integration.py`.
- [x] Verificar arrastre con ratón, redimensionado táctil virtual y apertura de ajustes en el componente real mediante QtTest.
- [x] Extraer el ciclo de vida del overlay y las conexiones de DCommon de la ventana principal.
- [x] Verificar que teclado y mando regresan de la ficha de Biblioteca a la lista.
- [x] Comprobar automáticamente que las fuentes propias figuran en el inventario de porteo.
- [x] Verificar la composición actual en Niri virtual a 720p y 1080p, con los tres temas y bloqueo Wayland aislado.
- [x] Repetir la matriz completa a escala del 140 % y comprobar la adquisición del bloqueo en cada caso.
- [x] Capturar la referencia Git anterior en 720p y 1080p y verificar fondos claros y oscuros con la matriz visual.
- [x] Retirar el dock sin consumidores y verificar la conservación de sus preferencias históricas.
- [x] Ajustar la navegación superior al espacio disponible junto a la isla.
- [x] Capturar y verificar la ficha y la vista previa de bloqueo en Niri virtual, junto a la referencia Git a 720p y 1080p.
- [x] Restaurar el foco anterior al cerrar paneles y modales, incluidos modales anidados y controles ocultos.
- [x] Verificar juego, overlay, captura y cierre con Dconsole real en Niri virtual y sin dispositivos físicos.
- [x] Revalidar los tokens compartidos de tipografía, espaciado y radios en Niri virtual a 720p y 1080p, con los tres temas al 140 %. Capturas en `.dev-state/dux-token-matrix-140/`.
- [x] Probar los enrutadores QML de teclado y mando con QtTest, incluidas prioridades de modales y overlay, retorno de ficha, edición, ajuste y foco. `make quick-test` supera 39 pruebas.
- [ ] Verificar interacción con mando y tacto físicos en Retroid Pocket 5 con Astra OS. El usuario realizará esta validación en el dispositivo.
- [ ] Verificar autenticación PAM y suspensión/reanudación en una sesión de prueba autorizada. Las pruebas automatizadas no usan credenciales reales.

Procedimiento para el propietario en [validación del dispositivo](../docs/validacion-dispositivo.md).
