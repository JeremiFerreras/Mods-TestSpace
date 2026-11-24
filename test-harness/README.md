# Test Harness de Mods

Armazon para construir y probar Minecraft 1.21.1 + NeoForge en dos entornos:

- servidor dedicado con limite de 4 GB de heap;
- cliente grafico preparado para Prism Launcher u otro launcher compatible.

## Requisitos

- Windows 10/11.
- PowerShell 7 recomendado.
- Java 21 en PATH.
- Una copia local del repositorio.
- Prism Launcher opcional para iniciar el cliente graficamente.

El perfil usa por defecto NeoForge 21.1.265, pero se puede cambiar en config/test-profile.json.

## Uso inicial

Desde la raiz del repositorio:

    pwsh ./test-harness/tools/Build-TestEnvironment.ps1
    pwsh ./test-harness/tools/Start-TestServer.ps1
    pwsh ./test-harness/tools/Run-SmokeTests.ps1
    pwsh ./test-harness/tools/Start-TestClient.ps1

El constructor copia automaticamente:

- servidor: 02 - SERVIDOR (solo servidor) + 03 - AMBOS (cliente y servidor);
- cliente: 01 - CLIENTE (solo cliente) + 03 - AMBOS (cliente y servidor).

Los archivos generados estan dentro de test-harness/runtime/ y no se mezclan con las carpetas originales.

## Politica de memoria

El servidor se inicia con Xms2G y Xmx4G. La alerta de memoria es 3584 MB. La generacion masiva de chunks sera una fase de estres separada mediante AllowChunkGeneration.

La primera version crea el entorno, copia mods, instala NeoForge, inicia el servidor, prepara el cliente y produce metricas y reportes. La cobertura profunda de cada objeto, bloque, entidad y GUI se agregara mediante manifiestos en tests/manifests/.


## Prueba del cliente

En Windows, prepara el entorno y sincroniza los mods con una instancia de Prism Launcher:

    pwsh ./test-harness/tools/Start-TestClient.ps1 -PrismLauncher "C:\Ruta\prismlauncher.exe" -PrismRoot "C:\Ruta\PrismLauncher" -InstanceId "mi-instancia" -PrepareOnly

Para arrancar la instancia y analizar el log:

    pwsh ./test-harness/tools/Start-TestClient.ps1 -PrismLauncher "C:\Ruta\prismlauncher.exe" -PrismRoot "C:\Ruta\PrismLauncher" -InstanceId "mi-instancia"

El analizador genera `runtime/client/client-report.json`. Comprueba el arranque del cliente, OpenGL/GLFW, Mixins, texturas, modelos, crashes y memoria insuficiente. Las pruebas de inventario, JEI, mapas, configuraciones, items y entidades siguen siendo una lista manual porque requieren interacción visual real.

En CI se usa una pantalla virtual y una cuenta offline de prueba; no se requieren credenciales reales. Se conserva una captura de pantalla y los logs como artefactos.


## Estado de la prueba grafica en CI

La prueba confirma que Prism Launcher se prepara y carga la instancia, pero un runner limpio no tiene una instalacion de Minecraft ya iniciada ni una cuenta validada para completar el primer bootstrap. Si no aparece `minecraft/logs/latest.log`, el reporte queda como `BLOCKED_LAUNCHER`; esto significa que Minecraft no llego a ejecutarse y no es un error atribuido a los mods.

Para probar la parte grafica real en tu PC, usa una instancia NeoForge 1.21.1 que ya haya arrancado una vez con tu cuenta, proporciona `PRISM_LAUNCHER_EXE`, `PRISM_LAUNCHER_ROOT` y `PRISM_INSTANCE_ID`, y ejecuta:

    pwsh ./test-harness/tools/Start-TestClient.ps1

Despues revisa `runtime/client/client-report.json`, `runtime/client/logs/latest.log` y la ventana del juego. El checklist manual cubre inventario, JEI, mapas, configuraciones, items, bloques y entidades.
