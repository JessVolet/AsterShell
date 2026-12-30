# Revisión de arquitectura de configuración

## Alcance

Revisión estática de SystemCenter, StateStore y FramePreferences frente al plan
de configuración de consola. Las recomendaciones son propuestas de trabajo.
La navegación física y la persistencia tras reinicio requieren comprobación
en ejecución.

## Navegación

- `SystemCenter.qml` mantiene una ruta y una zona de foco. La vista lateral
  genera destinos y subrutas en función de la ruta y de la búsqueda. Hoy la
  búsqueda compara etiquetas y deja de encontrar opciones internas si no se
  añaden al índice. Crear un catálogo compartido de destinos y términos,
  incluyendo ruta, sección, identificador del control y nombres alternativos.
  Al abrir un resultado, enfocar el control tras cargar la página.
- `focusSection` y `previewSection` cambian la ruta al mover el foco o el
  puntero. Esto puede destruir la página cargada. Mantener el bloqueo de
  vista previa cuando hay borradores y generalizar la protección de salida
  que hoy depende de `dc` y `hasUnsaved`. Verificar A, B, izquierda,
  teclado y búsqueda con cambios pendientes.
- `back()` tiene casos específicos para superficies, capturas y contraseña.
  Definir el orden de cierre de diálogo, teclado, detalle, contenido y lateral
  para cada página nueva. Restaurar el foco al control de origen cuando siga
  disponible y usar el primer control válido si fue eliminado.
- La navegación por mando usa `GamepadFocus.js`. Los controles nuevos deben
  exponer el contrato de foco existente. Los deslizadores consumen izquierda
  y derecha mientras se editan. Comprobar que se pueda salir del control y
  volver al lateral sin quedar atrapado.

## Persistencia y servicios

- `StateStore.qml` guarda explícitamente cada propiedad en `flush`, carga
  tipos validados al iniciar y programa guardado con un temporizador de 200 ms.
  Para cada preferencia nueva añadir propiedad, escritura, lectura validada
  y señal de guardado. Probar reinicio y archivo anterior sin la propiedad.
- `FramePreferences.qml` normaliza mediante `FrameSettings.js` y conserva
  migraciones de versiones. Las preferencias de superficie deben pasar por
  este contrato y mantener colores y opacidades independientes.
- Dconsole tiene sus propias operaciones de lectura y escritura. Esperar
  respuesta, reflejar errores y refrescar estado confirmado. Un cambio
  pendiente debe poder descartarse al cerrar la página. Los secretos
  permanecen en el proveedor y los campos de entrada no deben registrarse.
- Para operaciones del sistema, conservar una fuente de estado por servicio.
  Diferenciar lectura inicial, cambio externo y solicitud de usuario. La
  respuesta del servicio determina si el cambio se aplicó.

## Acciones de revisión

1. Definir el catálogo de rutas y capacidades antes de reorganizar el menú.
   Comprobar rutas antiguas, búsqueda con acentos y resultados sin coincidencias.
2. Verificar navegación con página vacía, servicio desconectado y diálogo
   abierto. Probar retorno después de retirar un dispositivo.
3. Guardar una preferencia, reiniciar y comprobar su valor. Cargar un archivo
   anterior y comprobar que se conservan las preferencias existentes.
4. Simular rechazo y desconexión de un proveedor. La interfaz debe recuperar
   el valor confirmado y mostrar el error sin bloquear el mando.
5. Revisar captura del mando con un juego activo. Si falla, evitar que el
   probador de ejes interprete entradas que el juego también recibe.
6. Registrar resultados visuales a 720p y con movimiento reducido. Reservar
   la validación de suspensión, autenticación y hardware para la RP5.

## Criterio de cierre

Cada opción entregada tiene un propietario de estado, una ruta navegable, una
respuesta visible ante fallos y evidencia de persistencia cuando corresponda.
Las pruebas físicas pendientes quedan registradas en el plan de entrega.
