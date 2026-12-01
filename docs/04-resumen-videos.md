# 4. Resumen de los videos de seguimiento

Transcripción automática local (Whisper `small`, español). Las marcas de tiempo son aproximadas.

## 4.1 Automatización de Pruebas – Seguimiento y clarificación de dudas (64 min)

**Conceptos**

- La automatización **no es un tipo de prueba**, es una estrategia para ganar velocidad y eficiencia, con construcción **modular y reutilizable**.
- **No todo se debe automatizar.** Criterios para elegir candidatos:
  - Funcionales: aplicación estable, ejecución frecuente (varias veces por sprint, regresiones), flujos críticos o de alto impacto, múltiples combinaciones de datos.
  - Técnicos: sin captcha, sin doble factor ni validaciones visuales complejas; ambientes estables; **datos autogestionados** (que la prueba no dependa de editar a mano un Excel o un feature).
  - De equipo: compromiso de todo el equipo; el mantenimiento es inevitable.
- **Pirámide de pruebas**: muchas unitarias, luego API (más fáciles y rápidas) y en la punta pocas E2E de UI sobre rutas críticas.
- Ciclo: planificación (selección de candidatos, alcance, **ROI**) → análisis de riesgos y dependencias → diseño (framework, patrón, utilidades genéricas, estrategia de datos) → desarrollo → ejecución (pipeline, métricas, reportes, notificaciones) → mantenimiento.
- La IA acelera la generación de código, pero **hay que entender Screenplay y sus capas** para saber dónde poner y cómo orquestar lo que genera.

**Screenplay con Serenity BDD (ejercicio de login en Demo Web Shop)**

- Stack: Java 17+, Gradle, Serenity BDD, Screenplay, Cucumber (Gherkin) y JUnit.
- `build.gradle`: **no dejar dependencias que no se usen o que no se sepan justificar**; en entrevistas con clientes preguntan para qué sirve cada una.
- `serenity.properties` **o** `serenity.conf` (usar uno u otro): driver (Chrome), capacidades, timeouts (p. ej. 10 s), reinicio del navegador, **capturas** (solo en fallas o antes/después según la estrategia) y **encoding UTF‑8** para soportar tildes.
- Paquetes: `userinterfaces`, `tasks`, `questions`, `models` (además `interactions`, `integrations`, `exceptions`, `utils`), `features`, `runners`, `stepdefinitions`, `hooks`.
- Tags en features y escenarios (`@regresion`, `@loginExitoso`) para filtrar desde el runner.
- **Hook `@Before`**: `OnStage.setTheStage(new OnlineCast())` y nombrar al actor (`theActorCalled`). En los pasos siguientes se usa `theActorInTheSpotlight()`.
- **`Given` = precondición en pasado → `wasAbleTo(...)`**; `When`/`Then` → `attemptsTo(...)` / `should(seeThat(...))`. Funcionalmente son iguales, pero el patrón exige esa semántica.
- Las tareas deben leerse como un guion (`EscribirLasCredencialesDeLogin`); CamelCase en clases y camelCase en métodos.
- `Targets` en `userinterfaces` con localizadores por `id` preferiblemente; XPath absolutos solo como último recurso.
- Copiar rutas de paquetes (glue) con *Refactor → Rename/Copy reference*, no a mano.

## 4.2 Pipelines CI/CD – Seguimiento y clarificación de dudas (34 min)

- El reto pide un pipeline (Jenkins o Azure); es la parte opcional pero recomendada.
- **Jenkins** como orquestador de CI/CD: arquitectura *controller + agentes*; **Pipeline as Code** con `Jenkinsfile` versionado en el repositorio (en Azure el equivalente es un YAML).
- Estructura del `Jenkinsfile` mostrada:
  1. Entorno y herramientas base (JDK, Gradle, variables).
  2. **Parámetros** elegibles al lanzar: ambiente (dev/QA/prod), navegador, conjunto de pruebas (todas, *smoke*, regresión, API) y limpiar el workspace.
  3. Opciones: historial de builds, *timeout*, evitar ejecuciones concurrentes.
  4. *Stages*: **Cleanup** → **Checkout** → **Información del ambiente** (versiones de Java, Gradle y SO para evitar el “en mi máquina sí funciona”) → **Configuración** (los parámetros se pasan como propiedades en tiempo de ejecución, sin modificar `serenity.properties`) → **Build** (`gradle clean build --no-daemon`) → **Pruebas** (filtradas por tags) → **Reporte** (`aggregate`) → **Publicar/Archivar** → limpieza final.
- `.gitignore` es clave: el agente compila desde cero, así que no se suben `build/`, `.gradle/`, `.idea/`.
- Si falla, revisar el log: puede ser el código, el pipeline mal parametrizado o el agente sin software instalado.
- El pipeline puede programarse (diario) o dispararse con cada despliegue.

## 4.3 ROI en Automatización de Pruebas – Seguimiento y clarificación de dudas (40 min)

- **ROI = (beneficio − costo) / costo**, expresado en %. Convierte el esfuerzo técnico en algo medible para el negocio.
- Costos: licencias, infraestructura, desarrollo inicial, **mantenimiento** (el costo oculto más grande; scripts frágiles destruyen el ROI).
- **Regla 80/20**: automatizar lo frecuente, repetitivo, crítico (rutas críticas, regresión, *smoke*). **No automatizar todo**: el “espejismo del 100 %” dispara costos.
- **Punto de equilibrio**: la automatización arranca más cara (construcción) y, a partir de cierta corrida, el costo acumulado manual la supera; desde ahí cada ejecución tiene costo marginal bajo. Se espera ver retorno en ~4–5 meses; si el análisis da 2–3 años, no conviene automatizar.
- El éxito no se mide por número de scripts, sino por reducción de tiempos de liberación, defectos y estabilidad.
- Ejercicio con plantilla: por funcionalidad se registran pantallas, objetos, casos, tiempo de preparación de datos, tiempo manual por caso, esfuerzo para automatizar, tiempo automatizado por caso, costo hora (manual 30 USD, automatización 50 USD), ejecuciones por sprint y horas de mantenimiento. En el ejemplo el punto de equilibrio llega en la **2.ª corrida**.
- La IA multiplica el ROI (autocuración de scripts, generación de casos) pero no reemplaza al analista: “te reemplaza alguien que sabe usarla mejor”.

## 4.4 Impacto en este proyecto

| Lección | Acción |
|---|---|
| `Given` con `wasAbleTo` | Ajustar los step definitions de precondición en el repo web. |
| Dependencias justificables | Eliminar las no usadas y documentar el propósito de cada una en los README. |
| `serenity.properties` **o** `serenity.conf` | Consolidar la configuración de Serenity en un solo archivo; capturas por paso, no por acción. |
| Parámetros del pipeline | `workflow_dispatch` con tags, ambiente y modo *headless*; paso de información del ambiente; `--no-daemon`. |
| ROI | Agregar el análisis de ROI del reto ([`06-roi.md`](06-roi.md)). |
