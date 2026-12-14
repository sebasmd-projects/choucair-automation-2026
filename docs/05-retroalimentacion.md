# 5. Retroalimentación

## 5.1 Resultado frente al reto

| Requisito del reto | Estado | Evidencia |
|---|---|---|
| Web: mínimo 2 flujos E2E con Screenplay + Serenity BDD | ✅ 4 features, 16 escenarios / 34 casos (incluye seguridad) | [`choucair-web-screenplay`](https://github.com/sebasmd-projects/choucair-web-screenplay), `docs/evidencias/` y reporte Serenity |
| Separación Tasks / Questions / Actors, localizadores, datos de prueba | ✅ | Paquetes `tasks`, `questions`, `userinterfaces`, `models`, `utils`; `id` / `data-test`; esquemas y tablas Gherkin |
| API con Karate: GET, POST, PUT/PATCH, DELETE | ✅ 72 escenarios: 33 funcionales + 39 de seguridad (ambientes `dev` y `qa`) | [`choucair-api-karate`](https://github.com/sebasmd-projects/choucair-api-karate), reporte Karate |
| Validación de status, schema, datos y datos dinámicos | ✅ | Schemas JSON, `bookingid` generado y encadenado, datos con Datafaker |
| 2 repositorios independientes en GitHub con README | ✅ | Más este repo índice |
| Historial de commits claro | ✅ `MAYOR.MENOR.FIX Título: descripción` + CHANGELOG | Autor único: Sebastian Morales |
| Pruebas de seguridad del login y de la API (tag `@security`) | ✅ Web: `login-security.feature`; API: `auth/auth-security.feature` (39 escenarios de seguridad) | READMEs de cada repo, sección de seguridad |
| Pipeline que ejecute web y API con reportes | ⚠️ Implementado en **GitHub Actions** (ci.yml por repo + orquestador), **pendiente de ejecución** | Requiere repos públicos (ver 5.4) |

## 5.2 Qué funcionó bien

- **Planeación primero**: el resumen y la especificación (`03-planeacion.md`) permitieron implementar los dos repos en paralelo sin retrabajo de estructura.
- **Modelo multiagente**: Opus planeó y revisó, Sonnet codificó cada repo en paralelo y Haiku ejecutó tareas mecánicas (descargas, instalación de Corretto/Gradle, transcripción).
- **Versiones verificadas** antes de codificar (Serenity 5.4.2, Karate 1.5.2, Gradle 9.3.1) y Corretto 21 forzado también en CI (`distribution: corretto`).
- **Datos dinámicos en la API**: cada escenario crea su propia reserva, así la suite es independiente del estado del servicio compartido y corre en paralelo.
- Las lecciones de los videos se aplicaron en una iteración 1.1.0: `wasAbleTo` en precondiciones, dependencias justificadas, configuración de Serenity unificada y pipeline parametrizado.

## 5.3 Problemas encontrados y cómo se resolvieron

| Problema | Causa | Solución |
|---|---|---|
| `AbstractMethodError` al ejecutar Cucumber | Serenity 5.4.2 trae Cucumber 8.0.4; se había declarado 7.x | Alinear `cucumber-junit-platform-engine` a 8.0.4 |
| Reportes rotos con tildes en Linux | Locale por defecto no UTF‑8 | `-Dfile.encoding=UTF-8` en `gradle.properties` y `encoding = UTF-8` en `serenity.conf` |
| ChromeDriver incompatible en el contenedor | Driver antiguo en el `PATH` | Selenium Manager resuelve la versión; sin rutas locales en la configuración |
| Restful‑Booker: DELETE → 201, DELETE repetido → 405, cuerpo incompleto → 500 | Comportamiento propio del servicio demo | Documentado y cubierto como escenarios negativos |
| GitHub Actions en `startup_failure` | Los repos de pruebas son **privados** y la cuenta no ejecuta Actions en privados | Hacer públicos los repos (acción del propietario) |
| Tags `vX.Y.Z` sin publicar | El entorno de trabajo no permite escribir tags en el remoto | Script [`scripts/crear-tags.sh`](../scripts/crear-tags.sh) para crearlos desde la máquina del autor |
| Títulos de commits 0.2.0–0.5.0 de la API sin tildes | Error menor de redacción | Se mantiene el historial (ya publicado); los siguientes commits usan tildes |

## 5.4 Pendientes del autor

1. **Hacer públicos** `choucair-web-screenplay` y `choucair-api-karate` (*Settings → Danger Zone → Change visibility*) y confirmar *Settings → Actions → Allow all actions*.
2. Volver a ejecutar los workflows (*Actions → CI → Run workflow*) y el orquestador *Full regression (Web + API)* de este repo; descargar los artefactos `serenity-report` y `karate-report` como evidencia.
3. Borrar la rama de diagnóstico `diag-actions` de `choucair-api-karate`.
4. Publicar los tags ejecutando `./scripts/crear-tags.sh` desde la raíz de este repositorio (con los repos web y API clonados como carpetas hermanas, como los deja `./start.sh`).
5. Diligenciar el plan de formación (Excel) con fechas y cumplimiento.

## 5.5 Mejoras propuestas (siguiente iteración)

- ✅ **Hecho en 1.4.0 (índice) / 1.5.0 (web y API)**: pruebas de seguridad del login (SQLi, XSS, caracteres especiales, unicode, textos largos, control de acceso) y de la API (payloads en `POST /auth`, endpoints protegidos, XSS almacenado como hallazgo documentado), y ejecución en paralelo (`-Dparallel.threads`, `-Dkarate.threads`, `start --paralelo`): la web pasa de ~69 s a ~35 s con 3 hilos y la API de ~28 s a ~14 s con 4 hilos. Guía de comandos para Windows en [`07-ejecucion-por-comandos.md`](07-ejecucion-por-comandos.md).
- Publicar el reporte Serenity en **GitHub Pages** para tener una URL de evidencia permanente.
- Matriz de navegadores (Chrome/Firefox/Edge) en el workflow web.
- Validación de contratos más estricta (JSON Schema draft) y pruebas de rendimiento ligeras con Karate Gatling.
- Notificaciones del pipeline (correo o Slack) al fallar.
- Medir el ROI real con los tiempos de ejecución que registre el pipeline (ver [`06-roi.md`](06-roi.md)).
