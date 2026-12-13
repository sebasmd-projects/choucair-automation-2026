# Changelog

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
