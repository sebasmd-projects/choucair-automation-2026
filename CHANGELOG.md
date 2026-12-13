# Changelog

## [1.3.1] Robustez del start
- `start.sh` y `start.ps1` fuerzan un locale UTF-8 en Linux y macOS cuando el sistema usa POSIX/C; antes Gradle fallaba al borrar reportes con tildes en el nombre.
- `start.sh` cuenta bien los escenarios fallidos de la web: el atributo `errors` del XML de Serenity no se leía y una suite fallida podía mostrar "0 fallidos".
- `scripts/crear-tags.sh` crea los tags `vX.Y.Z` a partir de los commits de `main` de los tres repos (sin hashes fijos) y respeta los existentes.

## [1.3.0] Plug and play
- `start.sh`, `start.ps1` y `start.bat` en la raíz: clonan o actualizan los repos web y API como carpetas hermanas y ejecutan ambas suites con un solo comando.
- Java portable: reutiliza JAVA_HOME o el del PATH solo si es Amazon Corretto 21 (los toolchains de los repos exigen vendor Amazon) y, si no, descarga Amazon Corretto 21 a `~/.choucair/jdk` sin administrador.
- Opciones `--tags`, `--web-tags`, `--api-tags`, `--headless`, `--env`, `--solo-web`, `--solo-api`, `--owner`, `--no-open` y `--help`; tabla resumen con aprobados/fallidos, tiempo y reportes; código de salida 0 solo si todo pasa.
- `.gitattributes` con fin de línea fijo para `.sh` (LF), `.bat` y `.ps1` (CRLF).
- README: sección "Inicio rápido: un solo comando" y `docs/setup-ambiente.md` actualizado (solo se necesita Git).

## [1.2.0] Pipeline manual
- Orquestador `full-regression.yml` solo con `workflow_dispatch` (se elimina el cron) y nuevo parámetro `owner` para apuntar a los repos web y API del dueño del fork.
- Token `REPOS_TOKEN` opcional (por defecto `github.token`, suficiente para repos públicos) y argumentos de Gradle como arreglos de bash.
- README: sección "Ejecutar el pipeline en GitHub (fork)" y ajustes de docs que mencionaban ejecución en push o diaria.

## [1.1.0] Inicio rápido
- Guía de 3 pasos: clonar, abrir en IntelliJ y ejecutar.
- Script de tags actualizado con las versiones 1.2.0 de web y API.

## [1.0.1] Rama principal
- El trabajo se publica en la rama `main`.
- El script de tags referencia commits por hash, sin depender de nombres de rama.

## [1.0.0] Retroalimentación
- Resultados frente al reto, problemas resueltos, pendientes y mejoras.
- Script para publicar los tags de versión de los tres repositorios.

## [0.4.0] Videos y ROI
- Resumen de los tres videos de seguimiento y lecciones aplicadas.
- Análisis de ROI de las suites web y API.
- Pipeline orquestador parametrizado (tags, ambiente) con información del ambiente.

## [0.3.0] Pipeline orquestador
- Workflow de GitHub Actions que ejecuta las suites web y API de ambos repositorios y publica sus reportes.

## [0.2.0] Ambiente
- Guía de instalación de Amazon Corretto 21, Git, IntelliJ IDEA y Gradle 9.3.1.

## [0.1.0] Planeación
- Resumen de la documentación del reto, alcance y plan con especificaciones por repositorio.
