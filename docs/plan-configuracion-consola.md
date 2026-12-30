# Plan de configuración de AsterShell como consola

## Alcance y evidencia

Este plan transforma las auditorías [DuxShell](auditoria-configuracion-dux.md) y
[Dconsole](auditoria-mando-dconsole.md) en trabajo implementable. Se revisó el
árbol actual de AsterShell, la copia local de DuxShell y los proyectos locales
`dconsole-ui` y `dconsole`. Los estados describen el código disponible en
estos checkouts. No certifican funcionamiento en la Retroid Pocket 5 con Astra
OS. La inspección visual de DuxShell y la revisión estática de Dconsole están
documentadas en las auditorías enlazadas.

El objetivo es que una persona pueda encender la consola, llegar a un juego,
usar el mando, conectar accesorios, ajustar la experiencia, suspender y
reanudar, y comprender un fallo. El centro rápido conserva acciones frecuentes.
Configuración contiene preferencias y operaciones que requieren más contexto.

## Reglas de arquitectura

1. `SystemCenter.qml` conserva rutas, búsqueda, foco y niveles de navegación.
   Las páginas presentan estado y solicitan acciones. No leen dispositivos
   físicos por su cuenta.
2. `StateStore.qml` guarda preferencias propias de AsterShell.
   `FramePreferences.qml` guarda superficies. Dconsole guarda sus perfiles,
   biblioteca y configuración a través de su IPC. Los cambios del sistema
   pertenecen a NetworkManager, PipeWire, UPower, logind, compositor u otro
   proveedor comprobado.
3. Cada opción tendrá proveedor, estado actual, capacidad de lectura, capacidad
   de escritura, necesidad de privilegios, efecto inmediato o diferido, error
   visible y método de reversión. Si falta proveedor, se muestra el motivo.
4. En entrada física hay un único responsable de captura. El probador del mando
   solicita `overlay.active` solo cuando necesita ejes y libera su solicitud al
   salir. Los perfiles virtuales permanecen bajo Dconsole.
5. La shell conserva Frame, CardInicio y Elementos como superficies distintas.
   Las preferencias visuales no alteran globalmente un color que pertenece a
   otra superficie. Las imágenes se escalan proporcionalmente.
6. Una acción que pueda cortar la única vía de entrada o dejar la pantalla
   ilegible tiene confirmación, plazo de reversión y ruta de recuperación.
7. Los adaptadores nuevos siguen la arquitectura Go y QML actual. Las
   interfaces QML consumen estados tipados y respuestas del servicio.

## Mapa de ubicación

| Lugar | Contenido |
| --- | --- |
| Centro de control | Wi-Fi, Bluetooth, volumen, brillo, batería, perfil de energía, reproducción, avisos, captura, ajustes y regreso al juego. |
| Configuración, Experiencia | Apariencia, superficies, movimiento, accesibilidad, isla, OSD, notificaciones y bloqueo visual. |
| Configuración, Dispositivo | Pantalla, batería, suspensión, hardware, almacenamiento, sonido y conectividad. |
| Configuración, Juegos y controles | Mandos, perfiles, biblioteca, fuentes, capturas, overlay y atajos de juego. |
| Configuración, Sistema | Cuenta actual, seguridad, fecha y región, versión, actualizaciones, diagnósticos. |
| Sección avanzada de Dconsole | Actividad, tareas, hooks, integraciones y parámetros técnicos cuya UI orientada a tareas aún no existe. |

La búsqueda indexará secciones y controles. Desde el lateral, derecha entra al
contenido. Izquierda vuelve al lateral. B cierra primero diálogo o teclado,
después vuelve al nivel anterior. A activa. Un control con cambios pendientes
conserva su borrador y pide guardar o descartar antes de abandonar la página.
El foco, las descripciones y los errores deben ser visibles a 720p.

## Inventario y adaptación

`Existente` significa que hay un consumidor o página en el código. `Parcial`
significa que faltan tareas esenciales. `Propuesto` requiere proveedor o UI.
Las rutas de DuxShell sirven como referencia de capacidades y organización,
sin copiar indiscriminadamente sus componentes de escritorio.

| Área | Situación comprobada | Qué traer y cómo adaptarlo | Resultado en consola |
| --- | --- | --- | --- |
| Apariencia y superficies | Tema, paletas, wallpaper, Frame y vidrio existen. | Organizar opciones de `ThemeSurfacesTab` y `MotionTab` por superficie con mini Inicio real. Persistir en preferencias existentes. | Cambios en vivo, restauración por superficie y vista previa con el wallpaper elegido. |
| Accesibilidad | Escala y movimiento reducido existen. | Incorporar contraste, tamaño de texto y densidad solo con consumidores identificados. Auditar foco y teclado en pantalla. | Navegación legible con mando y táctil, sin perder el elemento enfocado al cambiar escala. |
| Pantallas | Escala de shell y pantalla completa, sin gestión integral de salidas. | Tomar flujo de mostrar, aplicar y revertir de `DisplayConfigTab`. Adaptador del compositor para modos, orientación, frecuencia y salida externa. | Cambiar pantalla sin quedar a ciegas, con retorno temporizado al modo anterior. |
| Brillo y OSD | Brillo aparece en centro rápido según proveedor, sin página OSD general identificada. | Estado único de brillo y avisos breves para cambios reales. Configurar duración y posición. | Ver respuesta al cambiar brillo, volumen o perfil con teclas o mando. |
| Energía | UPower y perfiles según sistema, página básica. | Ajustes de `PowerSleepTab` y `BatteryTab` adaptados a batería interna y sesión de juego. logind para inactividad y suspensión. | Estado, autonomía estimada cuando exista, avisos y bloqueo al suspender. |
| Hardware y almacenamiento | Estados sueltos, sin inventario de dispositivo. | Lectura de CPU, RAM, discos y periféricos mediante adaptador Go. No presentar TDP ni salud de batería sin soporte real. | Saber qué está conectado, cuánto espacio queda y por qué falta una capacidad. |
| Mandos | Entrada de botones, háptica y editor genérico Dconsole. | Tomar diagrama y flujos de `GamepadView`. IPC de Dconsole para dispositivos, batería, prueba, perfiles, remapeo, vibración y atajos. | Probar y configurar cada mando desde la consola, con salida segura. |
| Audio y media | PipeWire, volumen, dispositivos y MPRIS. | Separar salida, entrada, reproducción y sonidos de interfaz, inspirados en `AudioTab`, `SoundsTab` y `MediaPlayerTab`. | Cambiar salida, probar sonido y controlar la reproducción sin duplicar estados. |
| Red y Bluetooth | Red Wi-Fi básica y accesos rápidos, Bluetooth parcial. | Unificar detalles de NetworkManager y proveedor Bluetooth. Ethernet y VPN por capacidad. | Ver conexión actual, conectar accesorio o Wi-Fi y comprender errores. |
| Avisos | Servidor opcional, feed y No molestar. | Reglas, prioridad, tiempo y ubicación de `NotificationsTab`. Comprobar dueño del servicio antes de activarlo. | Avisos durante juego según política, historial en centro y silencio reversible. |
| Isla y centro rápido | Isla y centro integrados al frame. | Opciones de actividades, orden, visibilidad y apertura inspiradas en Dux. Mantener una sola fuente de estado. | Acciones frecuentes al alcance del mando sin abrir Configuración. |
| Seguridad y bloqueo | Bloqueo, vista previa y opción al suspender. | Agrupar tiempo de bloqueo, método de apertura y apariencia. Autenticación por proveedor seguro existente. | Bloquear, suspender y volver con un comportamiento predecible. |
| Cuenta, fecha y región | Reloj fijo en formato español y versión V-Shell. | Cuenta actual, formatos y región mediante capacidades del sistema. Operaciones privilegiadas con servicio apropiado. | Fecha y hora correctas y ajustes de usuario comprensibles. |
| Biblioteca y capturas | Páginas propias y backend Dconsole. | Mantener catálogo, rutas ROM, arte y captura en sus páginas. Transformar JSON técnico en campos estructurados. | Encontrar juegos, reparar rutas, gestionar arte y capturas con el mando. |
| Aplicaciones en segundo plano | Dconsole puede reportar actividad y tareas. | Mostrar procesos relevantes para una sesión de juego, sin copiar administrador completo de escritorio. | Identificar juego activo y volver o cerrar con confirmación. |
| Actualizaciones y diagnóstico | Versión, canal, monitor de registros y actualizador de shell. | Diferenciar versión de shell, estado de Dconsole y versión del sistema. Mostrar resultado y recuperación. | Saber qué se actualizó y encontrar un fallo sin confundir commit con instalación. |
| Integraciones Dconsole | Discord, RetroAchievements, Steam, credenciales y hooks en formularios. | Mover ajustes de juego a páginas de integración cuando tengan UI específica. Mantener credenciales ocultas y operaciones por IPC. | Funciones opcionales descubiertas desde Juegos, sin sobrecargar ajustes básicos. |

Las funciones de escritorio de Dux, como dock, reglas de ventanas, espacios de
trabajo, widgets de escritorio y personalización de aplicaciones externas,
quedan fuera de este plan. Revaluarlas cuando una tarea concreta de consola
requiera una de ellas.

## Fases de implementación

Cada tarea es una entrega vertical. Los identificadores se usan para registrar
avance en [la lista de tareas](../tasks/todo-configuracion-consola.md). Cerrar
una fase exige los criterios indicados y una prueba de navegación con mando
simulado. Las pruebas físicas de suspensión, captura y pantalla externa se
harán en la RP5 antes de declarar esas funciones listas para distribuir.

### Fase 0. Contrato de capacidades y referencia

**C01. Matriz de proveedores.** Recorrer cada control actual de
`SystemCenter.qml`, `ShellSettings.qml`, `DconsoleSettings.qml` y centro
rápido. Registrar clave persistida, dueño, lectura, escritura, error y efecto.
Comprobar la API disponible de Dconsole y la versión de Dux solo como referencia.
Entrega una tabla de capacidades que impida controles sin efecto.

**C02. Recorridos y estados.** Definir pantallas de 720p para reposo, juego
activo, falta de red, mando desconectado y backend caído. Dibujar rutas de
foco, A, B y teclado. Conservar el frame actual.

**C03. Pruebas de base.** Capturar referencia de Configuración y centro rápido
en los temas AMOLED, Oscuro y Claro. Revisar qué acciones ya funcionan en
sesión aislada. Registrar aparte las pendientes de RP5.

**Salida de fase.** Cada opción propuesta tiene dueño y alcance; ninguna
página nueva depende de un comando supuesto.

### Fase 1. Estructura y persistencia

**C04. Navegación.** Reorganizar destinos en los cinco grupos del mapa,
sin duplicar la misma opción en dos páginas. Añadir búsqueda de opciones,
rutas profundas y retorno de foco. Migrar accesos existentes con compatibilidad.

**C05. Componentes.** Crear filas de ajuste, selección, deslizador, estado y
diálogo reutilizables con focos, descripción, error, bloqueo durante escritura y
teclado. Movimiento reducido debe suprimir desplazamientos de navegación.

**C06. Preferencias.** Versionar las preferencias nuevas de la shell en
`StateStore`. Migrar valores existentes de Frame, notificaciones y mando sin
restablecer personalización. Registrar cuándo una opción requiere reinicio.

**Salida de fase.** Se puede recorrer toda la estructura con cruceta, A y B
a 720p. Reiniciar conserva valores y la selección activa.

### Fase 2. Experiencia visual y avisos

**C07. Apariencia.** Integrar tema, paletas, wallpaper, Frame, CardInicio y
Elementos con una miniatura que use el mismo modelo de capas que Inicio.
Conservar el escalado proporcional del arte. Verificar que editar una superficie
no modifica otra.

**C08. Movimiento y accesibilidad.** Vincular escala, movimiento reducido,
foco y tamaños de control a consumidores reales. Mantener posiciones visibles
tras cambios de escala.

**C09. OSD.** Crear un servicio de eventos de cambios de volumen, brillo,
silencio y perfil. Ignorar lectura inicial. Un OSD nunca captura el mando.
Preferencias de duración y ubicación en la shell.

**C10. Notificaciones e isla.** Separar ventanas emergentes, historial y No
molestar. Incorporar orden y visibilidad de actividades de la isla sin duplicar
el proveedor de estado. Comprobar conflicto del servidor de notificaciones.

**Salida de fase.** Una acción produce un solo aviso, el historial permanece
al activar No molestar y el wallpaper se ve según cada superficie.

### Fase 3. Mando y sesión de juego

**C11. Identidad del dispositivo.** Presentar lista, alias, jugador, batería
si existe y estado de conexión desde Dconsole. Filtrar entrada por dispositivo
seleccionado y limpiar botones retenidos tras desconexión.

**C12. Probador.** Presentar diagrama, botones y gatillos. Solicitar captura
para ejes solo durante la prueba cuando sea seguro. Mostrar error de captura.
Cerrar la página libera su solicitud. Probar con juego activo y dos mandos.

**C13. Perfiles.** Editar perfil y remapeo por dispositivo. Implementar
vista previa, cancelar y guardar por IPC, con límite de tiempo y vía de
restauración si se pierde el control. Evitar combinar cambio global y cambio
por dispositivo en una sola elección.

**C14. Háptica y atajos.** Probar vibración breve, editar Guide y atajos,
mostrar conflictos con Steam y con acciones de la shell. Mantener la ruta de
salida aunque se remapeen botones.

**Salida de fase.** Un mando puede navegar, probarse, configurarse y volver
al juego. Un fallo de captura no controla simultáneamente juego y shell.

### Fase 4. Dispositivo y conectividad

**C15. Pantallas y brillo.** Añadir inventario y modos de pantalla mediante
compositor. Aplicar con cuenta atrás y reversión. Exponer brillo solo si la
salida lo permite. Probar salida externa.

**C16. Energía.** Unificar batería, carga y perfiles. Añadir avisos y política
de inactividad con logind. Verificar bloqueo antes de suspensión y reanudación
de audio, red y mando. Opciones de salud y límite de carga son condicionales.

**C17. Hardware y almacenamiento.** Mostrar información de dispositivo y
espacio de rutas usadas por biblioteca. Identificar discos retirados y permitir
reintento. Montar o expulsar solo mediante proveedor con permisos adecuados.

**C18. Red y Bluetooth.** Completar Wi-Fi y emparejamiento con estados de
error. Agregar Ethernet y VPN si se detectan capacidades. Las contraseñas
permanecen ocultas y fuera de registros.

**Salida de fase.** Cambios fallidos muestran motivo y restauran el valor
visible. Una pantalla externa inválida revierte sin intervención visual.

### Fase 5. Audio, bloqueo y sistema

**C19. Audio y media.** Salidas, entradas, silencio, prueba de sonido y
reproductor actual mediante PipeWire y MPRIS. Separar sonido de interfaz de
volumen de juego. Recuperar selección después de desconectar auriculares.

**C20. Seguridad y cuenta.** Organizar bloqueo, bloqueo al suspender y
apariencia. Mostrar cuenta actual. Cualquier cambio de autenticación o
cuentas necesita proveedor del sistema y prueba PAM en RP5.

**C21. Fecha y región.** Permitir formato de hora y fecha local en la shell.
Cambios de zona horaria o idioma requieren adaptador y permisos reales.
Verificar que reloj, calendario y avisos usan la misma preferencia.

**C22. Acerca de y diagnóstico.** Mostrar versión y revisión instalada,
servicios disponibles, registros y resultado de actualizaciones. Distinguir
actualización de shell, sistema y Dconsole.

**Salida de fase.** Desconectar audio o suspender no deja controles con estado
obsoleto. Acerca de identifica exactamente qué componente está ejecutándose.

### Fase 6. Contenido e integraciones

**C23. Biblioteca.** Reemplazar edición JSON de fuentes ROM por formularios
con validación, prueba de ruta y resultado de sincronización. Mostrar estado
instalado y rutas ausentes. Conservar la interfaz de portadas y su arte.

**C24. Capturas y procesos.** Galería, destino, espacio disponible y errores
de captura. Mostrar juego o proceso en primer plano y acciones de volver,
reanudar o cerrar según soporte real del daemon.

**C25. Integraciones.** Agrupar Steam, RetroAchievements y Discord como
opciones voluntarias de juego. Credenciales ocultas mediante acciones de
Dconsole. Hooks y parámetros técnicos permanecen en Avanzado hasta tener una
tarea y representación segura.

**Salida de fase.** Biblioteca y captura siguen siendo utilizables sin red.
Una integración ausente no bloquea el lanzamiento de juegos locales.

### Fase 7. Prueba integral en RP5 y entrega

**C26. Matriz de campo.** Probar táctil y mando físico, dos mandos, conexión y
desconexión en juego, suspensión, reanudación, batería baja, auriculares,
Bluetooth, Wi-Fi y salida externa cuando exista adaptador. Medir navegación a
720p y errores de foco.

**C27. Rendimiento y recuperación.** Medir apertura de Configuración, memoria
y respuesta de listas. Reiniciar Dconsole y shell durante una pantalla abierta.
Verificar reversión de perfiles y pantalla, y que los logs expliquen fallos.

**C28. Documentación.** Actualizar manual, rutas de Configuración, proveedor
de cada ajuste y procedimientos de recuperación. Eliminar accesos duplicados
que queden del editor técnico.

**Salida de fase.** Cada tarea básica de consola se completa con mando. Los
ajustes no soportados indican por qué y no simulan éxito. El resultado de RP5
queda registrado antes de publicar como compatible.

## Dependencias y decisiones pendientes

```text
C01-C03 → C04-C06 → C07-C10
                 ├→ C11-C14
                 ├→ C15-C18
                 └→ C19-C22
C11-C22 → C23-C25 → C26-C28
```

Las fases 2 a 5 pueden avanzar en paralelo después del contrato de la fase 1,
con coordinación sobre navegación y preferencias compartidas. Pantallas,
seguridad y acciones privilegiadas exigen revisar el proveedor de Astra OS.
Una opción sin proveedor comprobado se muestra como información o se pospone.

Las prioridades de esta entrega son navegación, mando, audio, energía, red,
biblioteca y recuperación. Después siguen pantallas externas, OSD detallado,
notificaciones avanzadas e integraciones. El orden dentro de una fase puede
ajustarse según lo que la RP5 realmente exponga.
