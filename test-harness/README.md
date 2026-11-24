# Test Harness de Mods

Armazón para construir y probar Minecraft 1.21.1 + NeoForge en dos entornos:

- servidor dedicado con heap máximo de 4 GB;
- cliente gráfico ejecutado con Gradle/ModDevGradle y conectado al servidor dedicado.

## Requisitos

- Windows 10/11 para las herramientas PowerShell.
- PowerShell 7 recomendado.
- Java 21 en PATH.
- Una copia local del repositorio.

El perfil usa NeoForge 21.1.265 por defecto y se puede cambiar en `config/test-profile.json`.

## Uso local

Desde la raíz del repositorio:

    pwsh ./test-harness/tools/Build-TestEnvironment.ps1
    pwsh ./test-harness/tools/Start-TestServer.ps1
    pwsh ./test-harness/tools/Run-SmokeTests.ps1

El constructor copia automáticamente:

- servidor: `Mods de SERVER, Con librerias` + `Mods Server + Cliente (con librerias)`;
- cliente: `Mods Cliente solo + con librerias` + `Mods Server + Cliente (con librerias)`.

Los archivos generados quedan dentro de `test-harness/runtime/` y no modifican las carpetas originales.

## Política de memoria

El servidor usa `Xms2G` y `Xmx4G`. La alerta está fijada en 3584 MB. La generación masiva de chunks se mantiene como fase de estrés separada para no confundir la estabilidad normal con un caso excepcional.

## Prueba gráfica del cliente

La prueba de CI está basada en el patrón de TinkersConstruct para 1.21.1 NeoForge, pero adaptada al objetivo de este repositorio:

1. instala el servidor dedicado NeoForge;
2. arranca el servidor con los mods de servidor y comunes;
3. prepara `test-harness/client-runner/run/mods` con los mods de cliente y comunes;
4. ejecuta `gradle runClient` mediante ModDevGradle;
5. conecta el cliente al servidor dedicado en `127.0.0.1:25565`;
6. verifica que el cliente entre al mundo;
7. entrega una captura del mundo y otra intentando abrir el inventario;
8. analiza crashes, Mixins, OpenGL/GLFW, modelos, texturas y errores críticos.

El runner reutilizable está en:

- `test-harness/client-runner/settings.gradle`;
- `test-harness/client-runner/build.gradle`.

El workflow es `.github/workflows/neoforge-client-smoke.yml`. Los artefactos incluyen logs, reporte y capturas. La prueba no depende de Prism Launcher ni de credenciales de Mojang/Microsoft.

El reporte también contabiliza duplicados de recetas y errores de EMI como hallazgos no necesariamente fatales. Esto permite detectar problemas visuales o de integración sin ocultarlos detrás de un criterio demasiado permisivo.

Las dependencias descubiertas durante las pruebas se registran en `config/test-profile.json` bajo `extraDependencies`. Actualmente incluye SuperMartijn642's Core Lib para satisfacer el mixin de Formations, y Resourceful Lib para Variants&Ventures. El constructor replica Cupboard al cliente porque Connectivity lo requiere aunque el JAR todavía esté almacenado en la carpeta de servidor.

## Auditoría de carpetas

La auditoría actual de `main` contiene 114 JAR, sin C2ME y sin JAR fuera de las tres carpetas de lado:

- `Mods Cliente solo + con librerias`: 8 mods.
- `Mods de SERVER, Con librerias`: 25 mods.
- `Mods Server + Cliente (con librerias)`: 81 mods.

C2ME fue retirado por riesgos de compatibilidad futura. Rhenium permanece como servidor-only y ThreadTweak como mod común. Formations y sus addons se conservan en la colección común para el servidor, pero se excluyen del staging del cliente porque su metadata actual declara el cliente como no soportado.

## Prueba de carga de chunks

El workflow `.github/workflows/neoforge-chunk-load-smoke.yml` ejecuta una prueba separada del arranque normal:

1. inicia un servidor NeoForge con los JAR de `main`;
2. usa Chunky para generar un cuadrado pequeño alrededor de `0,0`;
3. consulta `spark tps` y `chunky progress` cada 5 segundos;
4. mide RAM, TPS, progreso, WARN/ERROR y fallos críticos;
5. guarda `chunk-report.json`, `memory.csv` y los logs completos.

El radio predeterminado es de 128 bloques y se puede cambiar al lanzar el workflow manualmente. La prueba no pretende sustituir una generación masiva: sirve para detectar si la carga/generación normal de chunks provoca caídas de TPS, errores de mods o consumo excesivo de memoria.

## Pruebas funcionales cortas

Los workflows de servidor y cliente ejecutan `tests/functional_smoke.py` en mundos temporales. El servidor fuerza la colocación de una mina y una plantilla de puente. El cliente comprueba un cofre de 54 ranuras, tala un roble en supervivencia y recupera un objeto normal y un accesorio Curios después de una muerte real. Los informes `functional-server.json` y `functional-client.json` muestran el resultado por mod. Chunky sigue en su propia prueba de rendimiento.

## Cobertura funcional

La prueba automática valida arranque, conexión, renderizado básico y apertura del inventario. El manifiesto de pruebas está en `tests/manifests/client-smoke.json`; allí se pueden agregar casos para items, bloques, entidades, JEI/EMI, mapas, configuraciones y GUIs.

Las pruebas que necesiten interacción detallada deben añadirse como pasos explícitos del runner o como una fase manual local, porque una captura por sí sola no demuestra que un item o pantalla sea funcional.

## Estado y diagnóstico

Si el cliente no llega a conectarse, el workflow falla y conserva `client-console.log`, `client-latest.log`, `server-console.log` y cualquier captura parcial. La causa debe distinguirse entre:

- fallo de Gradle/NeoForge;
- fallo de carga de un mod;
- fallo de renderizado o assets;
- servidor no listo;
- cliente arrancado pero sin conexión.

## Fuente de mods

Los workflows de esta rama sincronizan las tres carpetas de mods desde `main`. Los JAR de prueba se mantienen en `main`; `test-harness` contiene únicamente el armazón, configuración y runners.
