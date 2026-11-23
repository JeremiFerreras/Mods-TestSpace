# Mods-TestSpace

Espacio de pruebas para Minecraft Java **NeoForge 1.21.1**.

## Organización

- **01 - CLIENTE (solo cliente):** mods que deben instalarse únicamente en el cliente.
- **02 - SERVIDOR (solo servidor):** mods destinados al servidor dedicado; no son necesarios en los clientes.
- **03 - AMBOS (cliente y servidor):** mods de contenido, generación, librerías comunes o modificaciones que deben estar presentes en ambos lados.
- **99 - REVISAR COMPATIBILIDAD:** archivos cuya ficha oficial no confirma NeoForge 1.21.1 aunque el nombre del archivo lo sugiera.

## Dependencias comprobadas

Las dependencias claras encontradas en las fichas de Modrinth/CurseForge ya están incluidas en la categoría correspondiente:

- Biomes O' Plenty → GlitchCore y TerraBlender.
- Quark → Zeta.
- Inventory Profiles Next → libIPN y Kotlin for Forge.
- YUNG's Better Caves/Dungeons → YUNG's API.
- Waystones → Balm.
- Advancement Plaques → Iceberg.
- Ice and Fire Community Edition → GeckoLib, Curios y Jupiter, presentes en el pack.

No se añadió una dependencia nueva porque la auditoría no encontró una dependencia obligatoria clara que faltara en el repositorio.

## Pendientes

- `rhenium-1.1.0+neo.jar` y `threadtweak-1.21.1-NeoForge-1.0.0.jar` quedan separados para prueba: sus fichas oficiales consultadas identifican soporte Fabric/Quilt, no una versión NeoForge confirmada.
- La organización no sustituye una prueba real de arranque del cliente y del servidor.
