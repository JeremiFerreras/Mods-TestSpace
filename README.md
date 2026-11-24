# Mods-TestSpace

Lugar de prueba de mods tanto cliente gráfico como servidor dedicado para Minecraft 1.21.1 + NeoForge.

## Organización

Los JAR están en la raíz del repositorio, organizados por lado:

- `Mods Cliente solo + con librerias`: 8 mods cliente.
- `Mods de SERVER, Con librerias`: 25 mods de servidor.
- `Mods Server + Cliente (con librerias)`: 81 mods comunes.

Total de la colección: 114 JAR. C2ME fue retirado por riesgo de compatibilidad futura.

No quedan JAR sueltos en la raíz.

## Pruebas

El armazón está en `test-harness/`. Sus workflows sincronizan estas tres carpetas desde `main` antes de ejecutar:

- servidor NeoForge con heap máximo de 4 GB;
- cliente gráfico NeoForge;
- prueba simple de conexión, carga de mundo, OpenGL, inventario y capturas;
- prueba separada de generación/carga de chunks con Chunky y medición de TPS.

Los avisos de assets y los mensajes importantes del servidor se conservan en los informes; los fallos críticos de carga, mixins, memoria o renderizado hacen fallar la prueba.
