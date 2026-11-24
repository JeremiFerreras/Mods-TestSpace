# Mods-TestSpace

Lugar de prueba de mods tanto cliente gráfico como servidor dedicado para Minecraft 1.21.1 + NeoForge.

## Organización

Los JAR están en la raíz del repositorio, organizados por lado:

- `Mods Cliente solo + con librerias`: 8 mods cliente.
- `Mods de SERVER, Con librerias`: 22 mods de servidor.
- `Mods Server + Cliente (con librerias)`: 72 mods comunes.

Total de la colección: 102 JAR. C2ME fue retirado por riesgo de compatibilidad futura.

No quedan JAR sueltos en la raíz.

## Pruebas

El armazón está en `test-harness/`. Sus workflows sincronizan estas tres carpetas desde `main` antes de ejecutar:

- servidor NeoForge con heap máximo de 4 GB;
- cliente gráfico NeoForge;
- prueba simple de conexión, carga de mundo, OpenGL, inventario y capturas.

Los avisos de assets se conservan en el informe; los fallos críticos de carga, mixins o renderizado hacen fallar la prueba.
