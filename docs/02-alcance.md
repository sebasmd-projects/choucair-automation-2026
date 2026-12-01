# 2. Qué hay que realizar (alcance)

## 2.1 Ambiente

| Herramienta | Versión | Notas |
|---|---|---|
| JDK | **Amazon Corretto 21** (LTS) | Cumple "Java 11 o superior"; Gradle 9 exige JVM 17+ para ejecutarse. |
| Gradle | **9.3.1** vía *Gradle Wrapper* | Cada repo trae `gradlew`; no hace falta instalar Gradle globalmente. |
| Git | 2.x | Autor de commits: solo el usuario (sin co‑autores). |
| IDE | **IntelliJ IDEA** (Community o Ultimate) | Plugins: Gherkin, Cucumber for Java, Karate (opcional). Configuraciones de ejecución compartidas en `.run/`. |
| CI | **GitHub Actions** | `actions/setup-java` con `distribution: corretto`. |

Guía paso a paso: [`setup-ambiente.md`](setup-ambiente.md).

## 2.2 Repositorios

| Repositorio | Contenido |
|---|---|
| [`choucair-automation-2026`](https://github.com/sebasmd-projects/choucair-automation-2026) | Índice: documentación del plan, resumen, retroalimentación y pipeline orquestador. |
| [`choucair-web-screenplay`](https://github.com/sebasmd-projects/choucair-web-screenplay) | Automatización web: Serenity BDD 5 + Screenplay + Cucumber sobre **SauceDemo**. |
| [`choucair-api-karate`](https://github.com/sebasmd-projects/choucair-api-karate) | Automatización API: Karate 1.5 sobre **Restful‑Booker**. |

## 2.3 Web – SauceDemo (`https://www.saucedemo.com`)

Flujos E2E (mínimo 2, se implementan 3):

1. **Autenticación**: login exitoso (`standard_user`), usuario bloqueado (`locked_out_user`), credenciales inválidas, logout.
2. **Compra completa**: login → agregar 2 productos → validar carrito → datos de checkout → validar resumen (subtotal = suma de precios) → finalizar → mensaje *Thank you for your order!*
3. **Gestión del carrito**: agregar y eliminar productos, contador del carrito, ordenar por precio (bajo → alto).

## 2.4 API – Restful‑Booker (`https://restful-booker.herokuapp.com`)

| Método | Endpoint | Validación |
|---|---|---|
| POST | `/auth` | token generado; credenciales inválidas → `Bad credentials` |
| GET | `/booking`, `/booking?firstname=` , `/booking/{id}` | 200, schema, datos |
| POST | `/booking` | 200, schema, datos enviados = recibidos, **`bookingid` dinámico** |
| PUT | `/booking/{id}` (token) | 200, actualización total |
| PATCH | `/booking/{id}` (token) | 200, actualización parcial |
| DELETE | `/booking/{id}` (token) | 201; GET posterior → 404 |
| Negativos | PUT/DELETE sin token | 403 |

## 2.5 Versionamiento

Semántico `MAYOR.MENOR.FIX`. Formato de commit:

```
MAYOR.MENOR.FIX Título: breve descripción

* cambio
* cambio
* cambio
```

Cada versión se etiqueta con `vMAYOR.MENOR.FIX` y se registra en `CHANGELOG.md`.
