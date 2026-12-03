# Choucair Automation 2026 – Reto de Automatización de Pruebas

Repositorio índice del reto de automatización (nivel inicial): documentación, planeación, pipeline orquestador y retroalimentación.

## Repositorios del reto

| Repositorio | Alcance | Stack |
|---|---|---|
| [choucair-web-screenplay](https://github.com/sebasmd-projects/choucair-web-screenplay) | Automatización web sobre [SauceDemo](https://www.saucedemo.com) | Serenity BDD 5 · Screenplay · Cucumber · Gradle 9.3.1 |
| [choucair-api-karate](https://github.com/sebasmd-projects/choucair-api-karate) | Automatización de APIs sobre [Restful-Booker](https://restful-booker.herokuapp.com) | Karate 1.5 · JUnit 5 · Gradle 9.3.1 |

## Inicio rápido (3 pasos)

Requisitos: Git, IntelliJ IDEA y Google Chrome (solo para web). El JDK Amazon Corretto 21 lo descarga Gradle automáticamente si no está instalado.

1. **Clonar**
   ```bash
   git clone https://github.com/sebasmd-projects/choucair-web-screenplay.git
   ```
   ```bash
   git clone https://github.com/sebasmd-projects/choucair-api-karate.git
   ```
2. **Abrir en IntelliJ**: *File → Open* → carpeta del repo → *Trust Project* y esperar la sincronización de Gradle.
3. **Ejecutar**: en el desplegable de configuraciones (arriba a la derecha) elegir **▶ Ejecutar todas las pruebas** y pulsar *Run*. Al terminar, la consola muestra el enlace `file:///…` al reporte (Serenity o Karate).

## Documentación

1. [Resumen de la documentación](docs/01-resumen.md)
2. [Alcance: qué hay que realizar](docs/02-alcance.md)
3. [Planeación y especificaciones](docs/03-planeacion.md)
4. [Resumen de los videos](docs/04-resumen-videos.md)
5. [Retroalimentación](docs/05-retroalimentacion.md)
6. [Análisis de ROI](docs/06-roi.md)

Guía de ambiente: [Corretto 21, Git, IntelliJ y Gradle 9.3.1](docs/setup-ambiente.md).

## Ambiente

| Herramienta | Versión |
|---|---|
| JDK | Amazon Corretto 21 (LTS) |
| Build | Gradle 9.3.1 (wrapper) |
| IDE | IntelliJ IDEA |
| VCS | Git + GitHub |
| CI | GitHub Actions |

## Versionamiento

Semántico `MAYOR.MENOR.FIX`; cada commit sigue el formato:

```
MAYOR.MENOR.FIX Título: breve descripción

* cambio
* cambio
```

Historial en [CHANGELOG.md](CHANGELOG.md). Para publicar los tags: [`scripts/crear-tags.sh`](scripts/crear-tags.sh).
