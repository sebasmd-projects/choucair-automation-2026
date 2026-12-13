# 3. Planeación

## 3.1 Modelo multi‑agente

| Rol | Modelo | Responsabilidad |
|---|---|---|
| Planeación / arquitectura / revisión | **Opus** | Resumen, alcance, especificaciones, revisión de entregables, retroalimentación. |
| Codificación y ejecución de tareas | **Sonnet** | Recibe estas especificaciones e implementa cada repositorio, ejecuta pruebas, corrige. |
| Scripts mecánicos | **Haiku** | Descargas, instalación de JDK/Gradle, transcripción, comandos sin análisis. |

## 3.2 Convenciones comunes (ambos repos)

- Gradle **9.3.1** con wrapper (`gradle wrapper --gradle-version 9.3.1`), DSL **Groovy** (`build.gradle`), `settings.gradle` con `rootProject.name`.
- Java toolchain `languageVersion = 21`; `options.encoding = 'UTF-8'`.
- Rutas y nombres de paquetes en ASCII (sin tildes ni ñ). Paquete base: `co.com.choucair`.
- `.gitignore` (`.gradle/`, `build/`, `target/`, `.idea/`, `*.iml`, `out/`), `.gitattributes` (`gradlew text eol=lf`, `*.bat text eol=crlf`), `.editorconfig`.
- Configuraciones de IntelliJ compartidas en `.run/*.run.xml` (tareas Gradle).
- `README.md`: descripción, stack, estructura, prerrequisitos (Corretto 21, Git, IntelliJ), ejecución (Linux/macOS y Windows), reportes, CI, versionamiento.
- `CHANGELOG.md` + tags anotados `vX.Y.Z`.
- Commits con el formato acordado, autor **Sebastian Morales**, **sin** líneas `Co-Authored-By` ni otras atribuciones.
- CI: `.github/workflows/ci.yml` en GitHub Actions — solo `workflow_dispatch` (ejecución manual desde un fork); `ubuntu-latest`; `actions/checkout@v4`, `actions/setup-java@v4` (`distribution: corretto`, `java-version: 21`), `gradle/actions/setup-gradle@v4`; sube reportes con `actions/upload-artifact@v4` (`if: always()`) y escribe un resumen en `$GITHUB_STEP_SUMMARY`.

## 3.3 Especificación – `choucair-web-screenplay`

Dependencias: `net.serenity-bdd:serenity-core / serenity-cucumber / serenity-screenplay / serenity-screenplay-webdriver / serenity-ensure` **5.4.2**, plugin `net.serenity-bdd.serenity-gradle-plugin` **5.4.2**, `org.junit.platform:junit-platform-suite`, `io.cucumber:cucumber-junit-platform-engine`, AssertJ, SLF4J simple.

```
src/test/java/co/com/choucair/saucedemo/
├── runners/          CucumberTestSuite (@Suite + @IncludeEngines("cucumber"))
├── stepdefinitions/  Login, Purchase, Cart step definitions + ParameterDefinitions (Cast/OnStage)
├── tasks/            Login, AddProductsToCart, RemoveProductFromCart, OpenCart, Checkout(FillInformation),
│                     FinishPurchase, SortProducts, Logout
├── interactions/     (solo si se requiere una interacción propia)
├── questions/        ErrorMessage, CartBadge, ProductsInCart, OrderSubtotal, ConfirmationMessage, ProductPrices, PageTitle
├── userinterfaces/   LoginPage, InventoryPage, HeaderMenu, CartPage, CheckoutInformationPage,
│                     CheckoutOverviewPage, CheckoutCompletePage  (Targets; preferir id / data-test)
├── models/           Credentials, CustomerInformation
└── utils/            Constants / lectura de datos de prueba
src/test/resources/
├── features/         authentication.feature, purchase.feature, cart.feature (Gherkin en español: # language: es)
├── serenity.conf     webdriver chrome, headless configurable, base url, environments
└── junit-platform.properties / cucumber.properties
serenity.properties   serenity.project.name
```

- Datos de prueba: `Esquema del escenario` + `Ejemplos` y `DataTable` → modelos.
- Tareas pequeñas y reutilizables con `Task.where("{0} ...")`; preguntas devuelven valores, las aserciones van en los steps (`theActorInTheSpotlight().should(seeThat(...))` o `Ensure`).
- Chrome headless por defecto en CI (`-Dheadless.mode=true`); en local se puede ver el navegador.
- Reporte: `./gradlew clean test aggregate` → `target/site/serenity/index.html`.
- Tags: `@authentication`, `@purchase`, `@cart`, `@smoke`.

Versiones (commits):

| Versión | Título |
|---|---|
| 0.1.0 | Estructura base: Gradle 9.3.1, Corretto 21 y Serenity BDD |
| 0.2.0 | Autenticación: flujo de login y logout con Screenplay |
| 0.3.0 | Compra completa: flujo E2E de checkout |
| 0.4.0 | Carrito: agregar, eliminar y ordenar productos |
| 0.5.0 | Integración continua: workflow de GitHub Actions |
| 1.0.0 | Entrega: README, configuraciones IntelliJ y evidencias |

## 3.4 Especificación – `choucair-api-karate`

Dependencias: `io.karatelabs:karate-junit5` **1.5.2**, JUnit Jupiter, `net.datafaker:datafaker` (datos dinámicos).

```
src/test/java/
├── karate-config.js                         baseUrl por entorno (karate.env), credenciales, headers
├── co/com/choucair/restfulbooker/
│   ├── RestfulBookerTest.java               Runner paralelo (Runner.path(...).parallel(n)), assert failCount == 0
│   ├── helpers/DataGenerator.java           reservas aleatorias (datafaker)
│   ├── auth/auth.feature                    token OK / Bad credentials
│   ├── common/create-token.feature          @ignore, reutilizable con callonce
│   ├── common/create-booking.feature        @ignore, reutilizable
│   ├── booking/get-booking.feature          GET lista, filtro, por id, 404
│   ├── booking/create-booking.feature       POST + schema + datos + id dinámico (Scenario Outline)
│   ├── booking/update-booking.feature       PUT y PATCH con token; 403 sin token
│   ├── booking/delete-booking.feature       DELETE 201 → GET 404; 403 sin token
│   └── booking/booking-lifecycle.feature    E2E: crear → consultar → PUT → PATCH → DELETE → 404
src/test/resources/  (o junto a los features)
├── schemas/booking-schema.json, booking-response-schema.json, booking-ids-schema.json
└── data/booking-template.json
```

- `build.gradle`: `sourceSets.test.resources.srcDir 'src/test/java'` excluyendo `**/*.java`; `test { useJUnitPlatform(); systemProperty 'karate.env', System.getProperty('karate.env'); systemProperty 'karate.options', ... }`.
- Header obligatorio `Accept: application/json`; autenticación por `Cookie: token=<token>`.
- Particularidades de Restful‑Booker: DELETE responde **201**; sin token → **403**; puede responder lento (configurar `readTimeout`, `retry`).
- Tags: `@smoke`, `@regression`, `@auth`, `@get`, `@post`, `@put`, `@patch`, `@delete`, `@e2e`.
- Reportes: `build/karate-reports/karate-summary.html` (+ JSON Cucumber).

Versiones (commits):

| Versión | Título |
|---|---|
| 0.1.0 | Estructura base: Gradle 9.3.1, Corretto 21 y Karate |
| 0.2.0 | Autenticación y consultas: POST /auth y GET /booking |
| 0.3.0 | Creación de reservas: POST con schema e ID dinámico |
| 0.4.0 | Actualización y eliminación: PUT, PATCH y DELETE |
| 0.5.0 | Integración continua: workflow de GitHub Actions |
| 1.0.0 | Entrega: README, configuraciones IntelliJ y evidencias |

## 3.5 Repositorio índice – `choucair-automation-2026`

| Versión | Título |
|---|---|
| 0.1.0 | Planeación: resumen, alcance y plan del reto |
| 0.2.0 | Ambiente: guía Corretto 21, Git, IntelliJ y Gradle 9.3.1 |
| 0.3.0 | Pipeline orquestador: ejecuta web y API desde GitHub Actions |
| 1.0.0 | Retroalimentación: resultados, evidencias y lecciones |

El pipeline orquestador (`.github/workflows/full-regression.yml`) hace checkout de ambos repos y ejecuta las dos suites; es solo manual (`workflow_dispatch`), usa el parámetro `owner` (por defecto el dueño del fork) y, si los repos son privados, requiere el secreto `REPOS_TOKEN` (PAT de solo lectura).

## 3.6 Criterios de aceptación

- `./gradlew clean test` pasa en local (Corretto 21) en ambos repos.
- Workflows de GitHub Actions en verde con reportes adjuntos como artefactos.
- README con instrucciones verificadas.
- Historial de commits con el formato acordado y tags por versión.
