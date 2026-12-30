# Infraestructura de apps

## VApps y aplicaciones nativas

Una VApp es una aplicación integrada en la shell. Su identificador y ciclo de
vida se declaran en `Modules/InternalApps.js`. Comparte frame, navegación y
servicios de la sesión. Configuración y Biblioteca son VApps residentes porque
otras partes de la shell consultan sus vistas. Reloj, Recientes y Centro de
software se cargan en el host bajo demanda. El retorno conserva la ruta anterior.

Las aplicaciones nativas de Linux se identifican por su entrada de escritorio
y se lanzan en el workspace Apps. Niri administra sus ventanas. Una entrada
externa no carga código QML dentro de la shell.

Reloj se abre desde el elemento Reloj de Inicio. El cronómetro conserva su
estado al cerrar la vista mientras la shell siga ejecutándose. Las alarmas
diarias se guardan en preferencias y se activan una vez por día local. El
sonido requiere `canberra-gtk-play` y un tema de sonidos con
`alarm-clock-elapsed`. La shell debe estar en ejecución cuando llegue la hora.
Las alarmas no despiertan el sistema suspendido.

## Contratos

SessionWindow conserva el frame y PanelNavigation controla la transición y el foco.
InternalApps.js identifica destinos confiables. Los destinos con ciclo `hosted`
se cargan en InternalAppHost y se descargan al terminar el cierre. Inicio conserva
su estado raíz. Biblioteca, Configuración, Notas y Multimedia mantienen sus
componentes actuales y sus rutas durante la migración.

Una app alojada recibe `theme`, `backend` (Dconsole) y `software` (servicio
compartido). Expone `closeRequested`, `focusContent()` y `gamepadPress(code)`.
Puede emitir `launchRequested(desktopId)`. El host usa componentes incluidos
en el paquete QML. No carga código de manifiestos externos.
El host conserva una ruta de retorno y restaura el foco al cerrar una app
alojada. Los menús transitorios conservan la app subyacente.

## Software

El Centro de software y el elemento añadible de Inicio comparten SoftwareService.
El supervisor Go posee las operaciones y guarda su historial en
`$XDG_STATE_HOME/vshell/software` o `~/.local/state/vshell/software`.
Cerrar la vista conserva la operación. Tras reiniciar el supervisor, una
operación que figuraba en curso pasa a estado desconocido. Se debe consultar el
proveedor antes de repetirla. El historial conserva las últimas 50 operaciones.

- Flatpak consulta instalaciones de usuario y sistema y sus remotos configurados.
- Instalar, actualizar y desinstalar requieren confirmación en la interfaz.
  El proveedor aplica sus permisos y políticas de autorización.
- El indicador consulta periódicamente los commits locales conocidos por Flatpak.
  La consulta manual de actualizaciones solicita información al remoto.
- rpm-ostree informa la versión activa y los deployments preparados. Preparar
  una actualización requiere confirmación. El reinicio sigue siendo una acción
  independiente del sistema.
- La comprobación de Atomic consulta el remoto sin preparar un deployment.
  Una operación Flatpak en curso puede cancelarse con confirmación. La
  cancelación solicita detener el proceso y el historial conserva el resultado.
  Las operaciones Atomic no ofrecen cancelación desde la interfaz.
- La búsqueda permite habilitar Flathub para el usuario con confirmación.
  Usa la URL oficial de [Flathub para Fedora](https://flathub.org/en/setup/Fedora).
  El servicio no acepta URLs ni comandos de texto libre.
- En la sesión aislada del lanzador se deshabilitan las mutaciones desde la vista.

## Lanzamiento externo

El helper valida el identificador y la entrada de escritorio antes de cambiar
al workspace Apps. Un resultado correcto indica que gtk-launch aceptó la
solicitud. La ventana y el proceso posterior pertenecen a Niri y a la app.
Si el lanzador devuelve error, se intenta volver a Inicio si Apps sigue enfocado.
Sin Niri, el helper valida la entrada y solicita el lanzamiento sin cambiar de
workspace. Sin ejecutable del supervisor configurado, la interfaz conserva el
lanzamiento directo mediante gtk-launch.

## Verificación

Las pruebas Go usan proveedores falsos para comprobar validación, persistencia
y errores. `tests/internal_apps_smoke.py` comprueba carga y descarga del host
con Quickshell. `tests/apps_supervisor_smoke.sh` prueba el supervisor real,
IPC y navegación QML con proveedores simulados en un entorno aislado.
Con `MEASURE_HOST=1` registra RSS agregado del árbol de procesos y tiempo
hasta detectar la vista mediante IPC. La medida incluye el coste de los comandos
IPC y no mide el primer fotograma visible.
## Sesión y autorización

En Niri nativo, `dev/run-niri-session.sh` inicia el agente de PolicyKit de
LXQt si está instalado y aún no está activo. Solo termina el agente que inició.
Las sesiones anidadas conservan su aislamiento. El sistema decide qué
operaciones requieren autenticación.

En desarrollo, `vshell --root` utiliza Quickshell del sistema si está disponible.
El runtime embebido requiere una versión de Qt compatible con la usada para
compilarlo. Para distribuir, construir y verificar el runtime en el sistema
objetivo.

## Validación en VShell, 29 de diciembre de 2026

- Se verificaron las vistas Software y Recientes en Niri y el retorno con Escape.
- Se habilitó Flathub para el usuario y se instaló, abrió y desinstaló
  GNOME Calculator. El historial registró las operaciones como completadas.
- Se preparó una actualización Atomic y se reinició la VM. El deployment
  45.20261229.0 arrancó correctamente y quedó disponible el anterior.
- Se usó una regla temporal de PolicyKit para la prueba de actualización por
  SSH. Se eliminó al terminar. La comprobación posterior de PolicyKit devolvió
  autorización, sin confirmar visualmente un diálogo de autenticación.
- El snapshot recuperable previo se llama
  `aster-apps-cold-20261229T204435Z`.
- Pasaron las pruebas Go con detector de carreras, JavaScript, QML y el
  recorrido aislado del supervisor. La validación física con mando y tacto
  sigue correspondiendo a una consola real.

## Launcher de aplicaciones

El elemento **Aplicaciones** se añade desde el editor de Inicio. También se
abre desde la pestaña Instaladas de la Tienda o mediante el IPC de Quickshell
con `quickshell ipc --path "$PWD/quickshell" --any-display call vshell applications`
desde la raíz del proyecto. El launcher reúne las VApps incluidas y las entradas
de escritorio de Linux. El supervisor lee las entradas XDG y sus exportaciones
Flatpak sin ejecutar sus comandos durante el inventario.

El mando usa la cruceta para moverse, LB/RB para cambiar el filtro, A para
abrir, Y para ver opciones y B para volver. El clic derecho abre las opciones
con ratón. Al volver de las opciones se recupera la selección anterior.

**Añadir a Inicio** crea un elemento en la cuadrícula disponible. Las VApps
usan su elemento registrado y las aplicaciones Linux guardan su ID de escritorio.
**Ver en la tienda** abre la ficha Flatpak si está disponible o una búsqueda.
**Desinstalar** se ofrece para paquetes Flatpak identificados y requiere
confirmación. Las aplicaciones nativas administradas por el sistema no se
eliminan desde el launcher. La disponibilidad de operaciones depende del
supervisor y de los permisos de la sesión.

Las tarjetas usan las propiedades de superficie de Elementos con el tipo
`launcher-tile`, editable en Apariencia. La apertura conserva el frame y las
rutas de retorno del host de VApps.
