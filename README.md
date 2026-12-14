# Choucair Automation 2026 – Reto de Automatización de Pruebas

Repositorio índice del reto de automatización (nivel inicial): documentación, planeación, pipeline orquestador y retroalimentación.

## Repositorios del reto

| Repositorio | Alcance | Stack |
|---|---|---|
| [choucair-web-screenplay](https://github.com/sebasmd-projects/choucair-web-screenplay) | Automatización web sobre [SauceDemo](https://www.saucedemo.com) | Serenity BDD 5 · Screenplay · Cucumber · Gradle 9.3.1 |
| [choucair-api-karate](https://github.com/sebasmd-projects/choucair-api-karate) | Automatización de APIs sobre [Restful-Booker](https://restful-booker.herokuapp.com) | Karate 1.5 · JUnit 5 · Gradle 9.3.1 |

## Inicio rápido: un solo comando

Requisito: **solo Git**. El JDK Amazon Corretto 21 se descarga solo (a `~/.choucair/jdk`, sin administrador) y Chrome lo descarga Selenium Manager si no está instalado.

```
git clone https://github.com/<cuenta>/choucair-automation-2026.git
cd choucair-automation-2026
start.bat           # Windows (o doble clic); desde PowerShell: .\start.bat
./start.sh          # Linux / macOS
```

El script clona (o actualiza con `git pull --ff-only`) los repositorios `choucair-web-screenplay` y `choucair-api-karate` como carpetas hermanas del índice, ejecuta las suites API y web, muestra una tabla resumen (resultado, aprobados/fallidos con su unidad, tiempo, ruta `file://` del reporte) y abre ambos reportes. Si una suite falla, la otra se ejecuta igual; el código de salida es 0 solo si ambas pasan.

**Preguntas interactivas.** En una consola real, si no se pasaron los flags correspondientes, el script pregunta `¿Ejecutar en modo headless (sin abrir el navegador)? [s/N]`, `¿Ejecutar en paralelo? [S/n]` y, si es paralelo, `¿Cuántos hilos? [3]` (1 a 16; se usa para los navegadores de la web y los hilos de Karate), e imprime `Configuración: headless=..., paralelo=...`. Con paralelo, API y web se ejecutan **a la vez** con su salida en `logs/api.log` y `logs/web.log`. Con `--sin-preguntas` (o `-y`) no pregunta y usa los valores por defecto (secuencial). Guía completa para Windows: [docs/07-ejecucion-por-comandos.md](docs/07-ejecucion-por-comandos.md).

| Opción | Descripción |
|---|---|
| `--tags "<expr>"` | Filtra ambas suites por tags (p. ej. `@smoke`) |
| `--web-tags "<expr>"` / `--api-tags "<expr>"` | Tags solo para web o solo para API (tienen prioridad sobre `--tags`) |
| `--headless` | Web con el navegador oculto (automático si no hay pantalla) |
| `--paralelo` (`--parallel`) | API y web a la vez, con escenarios en paralelo (logs en `logs/`) |
| `--secuencial` | API y luego web, 1 hilo en cada suite |
| `--hilos N` (`--threads N`) | De 1 a 16 (por defecto 3): navegadores de la web e hilos de Karate. Con N > 1 implica `--paralelo` |
| `--sin-preguntas` (`-y`, `--yes`) | No hace preguntas; usa los valores por defecto (secuencial, API con 4 hilos) |
| `--env dev\|qa` | Ambiente de la suite API (por defecto `dev`) |
| `--solo-web` / `--solo-api` | Ejecuta solo una de las suites |
| `--owner <cuenta>` | Cuenta de GitHub de la que se clonan los repos (por defecto, el dueño del remoto `origin` del índice; si no se puede determinar, `sebasmd-projects`) |
| `--no-open` | No abrir los reportes al terminar |
| `--help` | Muestra la ayuda |

Ejemplos:

```
start.bat --headless --paralelo --hilos 4
start.bat -y --tags @security
./start.sh --tags @smoke
./start.sh --solo-api --env qa
./start.sh -y --headless --paralelo --hilos 3 --no-open
```

En Windows se usan las mismas opciones (`start.bat --tags @smoke`); en PowerShell, `.\start.bat ...`.

### Cobertura de las suites

| Suite | Cobertura | Escenarios |
|---|---|---|
| Web (SauceDemo) | Autenticación, compra, carrito y seguridad del login (`login-security.feature`, `@security`: SQLi, XSS, caracteres especiales, unicode, textos largos, campo contraseña oculto y control de acceso) | 16 escenarios / 34 casos |
| API (Restful-Booker) | GET, POST, PUT, PATCH, DELETE, E2E y seguridad (`auth/auth-security.feature`, `@security`: payloads maliciosos en `POST /auth`, endpoints protegidos y XSS almacenado) | 72 escenarios (33 funcionales + 39 de seguridad) |

Tiempos medidos en modo headless: web 69 s secuencial frente a 35 s con 3 hilos; API 28 s con 1 hilo frente a 14 s con 4 hilos; `start` global ~77 s secuencial frente a ~40 s con `--paralelo --hilos 3`.

### Alternativa: IntelliJ IDEA

1. **Clonar** los repositorios `choucair-web-screenplay` y `choucair-api-karate` (o dejar que `start` los clone).
2. **Abrir en IntelliJ**: *File → Open* → carpeta del repo → *Trust Project* y esperar la sincronización de Gradle (requiere IntelliJ IDEA y, para web, Google Chrome; Gradle descarga Corretto 21 si falta).
3. **Ejecutar**: en el desplegable de configuraciones elegir **▶ Ejecutar todas las pruebas** y pulsar *Run*. Al terminar, la consola muestra el enlace `file:///…` al reporte (Serenity o Karate).

## Ejecutar el pipeline en GitHub (fork)

Los workflows se ejecutan **solo de forma manual** (`workflow_dispatch`); no hay ejecuciones por `push` ni programadas. Para correrlos desde su propia cuenta:

1. **Fork**: haga fork de los **tres repositorios con el mismo nombre** (`choucair-web-screenplay`, `choucair-api-karate` y `choucair-automation-2026`). El orquestador toma por defecto los repositorios web y API del dueño del fork; si los tiene en otra cuenta u organización, indíquela en el parámetro `owner`.
2. **Habilitar workflows**: en cada fork abra la pestaña **Actions** y pulse **I understand my workflows, go ahead and enable them**.
3. **Ejecutar**: en `choucair-automation-2026` elija el workflow **Full regression (Web + API)** → **Run workflow** y complete los parámetros (`owner`, `web_tags`, `api_tags`, `environment`). También puede ejecutar el workflow **CI** de cada repositorio por separado.
4. **Reportes**: al terminar, descargue los artefactos **serenity-report** (abrir `index.html`) y **karate-report** (abrir `karate-summary.html`).

Los repositorios públicos funcionan con el token por defecto; si son privados, cree el secreto `REPOS_TOKEN` (PAT con permiso *Contents: Read*).

## Documentación

1. [Resumen de la documentación](docs/01-resumen.md)
2. [Alcance: qué hay que realizar](docs/02-alcance.md)
3. [Planeación y especificaciones](docs/03-planeacion.md)
4. [Resumen de los videos](docs/04-resumen-videos.md)
5. [Retroalimentación](docs/05-retroalimentacion.md)
6. [Análisis de ROI](docs/06-roi.md)
7. [Ejecución por comandos (Windows, CMD y PowerShell)](docs/07-ejecucion-por-comandos.md)

Guía de ambiente: [Corretto 21, Git, IntelliJ y Gradle 9.3.1](docs/setup-ambiente.md).

## Ambiente

| Herramienta | Versión |
|---|---|
| JDK | Amazon Corretto 21 (LTS) |
| Build | Gradle 9.3.1 (wrapper) |
| IDE | IntelliJ IDEA |
| VCS | Git + GitHub |
| CI | GitHub Actions (ejecución manual) |

## Versionamiento

Semántico `MAYOR.MENOR.FIX`; cada commit sigue el formato:

```
MAYOR.MENOR.FIX Título: breve descripción

* cambio
* cambio
```

Historial en [CHANGELOG.md](CHANGELOG.md). Para publicar los tags: [`scripts/crear-tags.sh`](scripts/crear-tags.sh).
