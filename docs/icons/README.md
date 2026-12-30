# Iconos de AsterShell

## Colección

La fuente es `@material-design-icons/svg` 0.14.15, con licencia Apache 2.0.
Se incorporaron 2.122 nombres y cinco estilos originales, 10.610 SVG en total.
El [archivo original](../../assets/icons/material-design-icons-0.14.15-svg.zip)
incluye la licencia y los SVG sin modificar. Consultar también
[avisos de terceros](../../THIRD_PARTY_NOTICES.md). Los nombres y marcas de
terceros conservan sus derechos correspondientes.

- [Galería visual con búsqueda y categorías](material-gallery.html), se abre en un navegador sin conexión.
- [Índice por categoría](material-catalog.md) y [metadatos JSON](material-catalog.json).
- [Roles semánticos](../../dev/icons/roles.json), la fuente editable de los nombres de uso.
- [Clasificación por nombre](../../dev/icons/categories.mjs), una ayuda para navegar todo el paquete.
  La categoría principal es orientativa. Un icono puede servir en varios módulos.

## Uso en QML

Preferir un rol semántico para que una futura colección pueda cambiar la imagen
sin modificar cada pantalla.

```qml
Glyph {
    width: 24
    height: 24
    name: "network.bluetooth"
    tint: theme.colors.primary
}
```

También se admite un nombre Material explícito, como `material:settings_remote`.
Los nombres históricos, como `brand`, siguen disponibles con su geometría original.
El estilo predeterminado es `round`. Se puede elegir `style: "filled"`,
`"outlined"` o `"sharp"` para una instancia. Two Tone está archivado como
SVG original y aún no se renderiza en QML porque requiere varias capas de color.

## Incorporar otro paquete

`quickshell/Services/Icons/IconRegistry.js` contiene el registro de adaptadores.
Añadir un adaptador con `paths` y `roles`. Cada entrada de `paths` es una
lista de objetos `{ d, odd }`, con trazados SVG en un área de 24 × 24.
`roles` relaciona el identificador semántico con el nombre del paquete.
El selector `pack` de `Glyph` usa el adaptador registrado y recurre a Material
cuando falta un rol. La selección global por el usuario todavía no está implementada.
Los iconos multicolor requieren ampliar el renderizador antes de incorporarse.

## Regenerar

Editar los roles o las reglas de clasificación y ejecutar desde la raíz del proyecto

```bash
node dev/icons/import-material.mjs /ruta/a/@material-design-icons/svg
node --test tests/icon-catalog.test.cjs
bash tests/icon_catalog_smoke.sh
```

El generador valida nombres y licencia y vuelve a crear los archivos de
`Services/Icons/Packs`, `MaterialRoles.js` y el catálogo. Evitar editar esos
archivos generados manualmente. La prueba de Quickshell requiere `qs`.
