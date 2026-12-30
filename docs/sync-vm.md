# Sincronización con VShell

Desde la raíz del proyecto

```bash
dev/sync-vm.sh status
dev/sync-vm.sh sync --dry-run
dev/sync-vm.sh sync
```

`sync` compara ambos árboles con la última huella común. Si cambió un solo
lado, copia hacia el otro y verifica el resultado por checksum. Si ambos
cambiaron de forma distinta, se detiene. Consultar `push --dry-run` y
`pull --dry-run` para revisar el conflicto antes de combinar los cambios.

También existen `push` y `pull` explícitos. Para una primera sincronización
sin base común, revisar la simulación y usar `init-push` o `init-pull` según
el origen elegido. Estas dos órdenes pueden reemplazar cambios del destino.
Los archivos reemplazados o eliminados se guardan en una carpeta de respaldo
en el destino. En la VM se usa `~/.local/state/aster-rsync-backups/` y en el
equipo local `.dev-state/rsync/backups/`.

Se sincronizan fuentes, permisos, enlaces y archivos de proyecto. Se excluyen
`.git`, `.dev-state`, cachés, `node_modules`, archivos de entorno y claves,
binarios en `core/bin` y los recursos de compilación embebidos. Cada equipo
conserva sus propios datos de ejecución y binarios. El script no hace commits,
push a GitHub, compilación ni reinicio de la shell.

La conexión predeterminada usa `vshell@192.168.122.232`,
`~/.ssh/id_ed25519` y el archivo de claves de host
`/tmp/aster-vshell-vm-known-hosts`. Se pueden cambiar con
`ASTER_SYNC_HOST`, `ASTER_SYNC_REMOTE` (ruta relativa al home remoto),
`ASTER_SYNC_IDENTITY` y `ASTER_SYNC_KNOWN_HOSTS`. La clave de host debe estar
verificada previamente. El script requiere rsync, SSH y herramientas GNU en
ambos equipos.
