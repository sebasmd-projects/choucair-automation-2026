# 1. Resumen de la documentación

Fuente: `plan.zip` y `videos.zip` (sebasmd.com/choucair).

## 1.1 Reto de Automatización de Pruebas – Nivel Inicial (`Reto de Automatización de Pruebas.docx`)

Objetivo: aplicar los fundamentos de automatización web y de servicios con buenas prácticas de diseño, control de versiones e integración continua.

| Bloque | Exigencia |
|---|---|
| **Web** | Mínimo **2 flujos E2E** completos, patrón **Screenplay**, **Serenity BDD**. Sitios sugeridos: serenity.is/demo, demoblaze, demoqa, formy, opencart, **saucedemo**. Buenas prácticas: separación Tasks / Questions / Actors, buenos localizadores, escenarios legibles, manejo básico de datos de prueba. |
| **API** | **Karate Framework** obligatorio sobre una API pública. Métodos mínimos: **GET, POST, PUT o PATCH, DELETE**. Validar código HTTP, estructura (schema) de la respuesta, datos específicos y **datos dinámicos** (IDs generados). |
| **Control de versiones (obligatorio)** | **Dos repositorios independientes en GitHub** (web y API); prohibido mezclarlos. Cada uno con código organizado, `README.md` (descripción + instrucciones de ejecución) y commits claros y coherentes. |
| **Integración continua** | Pipeline (Azure DevOps o Jenkins en el documento) que ejecute pruebas web y de API y genere reportes si es posible. |
| **Entregables** | Repos con código y README, evidencia de ejecución (reportes/capturas), URL o evidencia del pipeline. |

> Ajuste acordado con el usuario: la CI se implementa con **GitHub Actions** (no Azure DevOps).

## 1.2 Guía de repositorio y pipeline en Azure DevOps (`Guía-Creación Repositorio y Pipeline en Azure DevOps.docx`)

Guía de José A. Asprilla para un proyecto Serenity + Screenplay + Cucumber + Gradle. Ideas que se reutilizan aunque la CI sea GitHub Actions:

- Java 17+ (usaron 21); el proyecto debe pasar en local con `gradlew clean test` **antes** de subirlo.
- Evitar tildes, ñ y espacios en rutas/carpetas (problemas de encoding en agentes).
- `.gitignore` con `.gradle/`, `build/`, `target/`, `.idea/`, `*.iml`.
- El wrapper de Gradle (`gradlew`, `gradlew.bat`, `gradle/`) debe quedar en la **raíz** del repo.
- Pipeline versionado como YAML dentro del repositorio.
- Errores típicos: wrapper no encontrado, rutas con tildes, `pwsh` ausente en el agente.

## 1.3 Plan de formación (`Plan Formacion Automatizacion.xlsx`)

Inicio: **2026-11-26**. Total estimado **77 h** de cursos Choucair Academy + material de YouTube:

| Tema | Horas |
|---|---|
| Automatización de Pruebas | 4 |
| POO | 4 |
| Buenas prácticas de programación | 6 |
| Gherkin & Cucumber | 2 |
| Gradle & Maven | 3 |
| Java básico (+ examen 1 h) | 9 |
| Git básico | 6 |
| Postman | 7 |
| Localizadores | 2 |
| Automatización Web Screenplay con Gradle | 12 |
| Karate Framework | 8 |
| DevOps (conceptos + pipeline) | 8 |
| Playwright | 4 |
| Entrega | 2 |

Debe diligenciarse a diario (cumplimiento, evaluaciones, fechas).

## 1.4 Videos de seguimiento y clarificación de dudas

| Video | Duración |
|---|---|
| Automatización de Pruebas – Seguimiento y clarificación de dudas | 64 min |
| Pipelines CI/CD – Seguimiento y clarificación de dudas | 34 min |
| ROI en Automatización de Pruebas – Seguimiento y clarificación de dudas | 40 min |

El resumen detallado de cada video se agrega en [`04-resumen-videos.md`](04-resumen-videos.md) una vez finalizada la transcripción automática (Whisper local).
