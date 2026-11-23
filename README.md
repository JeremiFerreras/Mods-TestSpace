# Mods-TestSpace

Espacio de pruebas para Minecraft Java **NeoForge 1.21.1**.

## Organización

- **01 - CLIENTE (solo cliente):** mods que deben instalarse únicamente en el cliente.
- **02 - SERVIDOR (solo servidor):** mods destinados al servidor dedicado; no son necesarios en los clientes.
- **03 - AMBOS (cliente y servidor):** mods de contenido, generación, librerías comunes o modificaciones que deben estar presentes en ambos lados.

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

## Notas de compatibilidad

- Rhenium 1.1.0 NeoForge es una optimización de memoria de entorno servidor.
- ThreadTweak Reforged 1.0.0 tiene versión NeoForge y su entorno es cliente-servidor.
- La organización no sustituye una prueba real de arranque del cliente y del servidor.
