# 7. Ejecución por comandos (enfoque Windows)

Guía para ejecutar las suites desde la consola, sin IntelliJ. El enfoque principal es **Windows** (CMD y PowerShell); al final hay una sección breve para Linux y macOS.

Hay dos formas de ejecutar:

1. **`start.bat` del repositorio índice**: clona o actualiza los repos web y API, resuelve Java y ejecuta ambas suites con una tabla resumen.
2. **`gradlew.bat` dentro de cada repositorio**: ejecuta una sola suite con control total de las propiedades.

## 7.1 Requisitos

| Requisito | Detalle |
|---|---|
| Windows 10 u 11 | Con CMD y Windows PowerShell 5.1 (viene incluido) o PowerShell 7 |
| Git | <https://git-scm.com>. Es lo único que debe instalar para usar `start.bat` |
| Java | Amazon Corretto 21. `start.bat` lo descarga solo a `%USERPROFILE%\.choucair\jdk\corretto-21` si falta. Para `gradlew.bat` directo, instálelo (ver [setup-ambiente.md](setup-ambiente.md)) y verifique `java -version` |
| Google Chrome | Para la suite web. El driver lo gestiona Selenium Manager; si no hay Chrome, lo descarga Chrome for Testing |
| Conexión a Internet | Las pruebas usan <https://www.saucedemo.com> y <https://restful-booker.herokuapp.com> |
| Contraseña de SauceDemo | Opcional: si no se define `SAUCE_PASSWORD`, se usa la contraseña pública de SauceDemo de `serenity.conf` (ver 7.5) |

Gradle no se instala: ambos repos incluyen el wrapper (`gradlew.bat`).

## 7.2 `start.bat` del repositorio índice

### Doble clic

Haga doble clic en `start.bat` (en la raíz de `choucair-automation-2026`). Se abre una consola, el script hace las preguntas de 7.3, ejecuta las suites, muestra la tabla resumen, abre los reportes y espera una tecla antes de cerrar la ventana.

### Desde CMD o PowerShell

Abra la carpeta del repo y ejecute con flags. `start.bat` solo reenvía los argumentos a `start.ps1` (con `-ExecutionPolicy Bypass`, por lo que no hay que cambiar la política de scripts).

```bat
start.bat
start.bat --headless --paralelo --hilos 4
start.bat -y --tags @security
start.bat -y --headless --paralelo --hilos 3 --no-open
start.bat --solo-api --env qa
start.bat --tags "@smoke and not @cart" --headless
```

En PowerShell se antepone `.\` (`.\start.bat --headless --paralelo --hilos 4`). También se puede llamar directamente a `start.ps1` con parámetros de PowerShell: `.\start.ps1 -SinPreguntas -Headless -Paralelo -Hilos 4`.

| Opción | Descripción |
|---|---|
| `--tags "<expr>"` | Filtra ambas suites por tags (p. ej. `@smoke`, `@security`) |
| `--web-tags "<expr>"` / `--api-tags "<expr>"` | Tags solo para web o solo para API (tienen prioridad sobre `--tags`) |
| `--headless` | Web con el navegador oculto |
| `--paralelo` (`--parallel`) | Ejecuta API y web **a la vez**, con escenarios en paralelo |
| `--secuencial` | API y luego web, un escenario tras otro (1 hilo en cada suite) |
| `--hilos N` (`--threads N`) | De 1 a 16: navegadores de la web e hilos de Karate. Por defecto 3. Con N > 1 implica `--paralelo` |
| `--sin-preguntas` (`-y`, `--yes`) | No hace preguntas; usa los valores por defecto |
| `--env dev\|qa` | Ambiente de la API (por defecto `dev`) |
| `--solo-web` / `--solo-api` | Ejecuta una sola suite |
| `--owner <cuenta>` | Cuenta de GitHub de la que se clonan los repos (por defecto la del remoto `origin` del índice) |
| `--no-open` | No abre los reportes al terminar |
| `--help` | Muestra la ayuda |

Códigos de salida: `0` si todo pasó, `1` si alguna suite falló o no pudo ejecutarse, `2` si un flag es inválido (por ejemplo `--hilos 0` o `--hilos 20`).

### Tabla resumen

Al final se imprime una tabla con el resultado de cada suite. Las unidades son distintas: la web cuenta **casos** (cada fila de un esquema de escenario cuenta como un caso, según los `SERENITY-JUNIT-*.xml`) y la API cuenta **escenarios**:

```
Suite  | Resultado     | Aprobados/Fallidos (unidad)            | Tiempo   | Reporte
API    | APROBADA      | 72 aprobados / 0 fallidos (escenarios) | 14 s     | file:///.../karate-summary.html
Web    | APROBADA      | 34 aprobados / 0 fallidos (casos)      | 35 s     | file:///.../index.html
```

## 7.3 Preguntas del script

Si la sesión es interactiva (una consola real) y no se pasó `--sin-preguntas`, el script pregunta lo que no se indicó por flag. Enter acepta el valor por defecto; se acepta `s`, `si`, `sí`, `y`, `yes` y `n`, `no` sin distinguir mayúsculas.

1. `¿Ejecutar en modo headless (sin abrir el navegador)? [s/N]` (por defecto No).
2. `¿Ejecutar en paralelo? [S/n]` (por defecto Sí).
3. `¿Cuántos hilos? [3]` (solo si es paralelo; entero de 1 a 16, si no es válido repite la pregunta). El número se usa para los navegadores de la web **y** para los hilos de Karate.

Después imprime la configuración elegida:

```
Configuración: headless=Sí, paralelo=Sí (3 hilos)
```

Cada pregunta se omite si ya se pasó su flag. Sin preguntas (`-y`, entrada redirigida o CI) los valores por defecto son: navegador visible, ejecución secuencial, web con 1 hilo y API con sus 4 hilos habituales.

### Qué pasa con paralelo = Sí

- API y web se ejecutan **simultáneamente**; la salida de cada una va a `logs\api.log` y `logs\web.log` (la carpeta `logs\` está en `.gitignore`).
- La consola muestra qué suite está en curso, avisa cuando termina cada una y, al final, imprime la tabla resumen con la ruta de cada log. Si una suite falla, se muestran las últimas líneas de su log.
- La web recibe `-Dparallel.threads=N` y la API `-Dkarate.threads=N`.
- Con paralelo = No se mantiene el comportamiento clásico: primero la API y luego la web, con la salida en la consola.

## 7.4 Comandos Gradle directos por repositorio

Ejecute desde la carpeta de cada repo (`choucair-web-screenplay` o `choucair-api-karate`). Para Gradle directo, `JAVA_HOME` debe apuntar a Corretto 21 (o estar en el `PATH`).

### Web (`choucair-web-screenplay`)

**CMD:**

```bat
gradlew.bat clean test
gradlew.bat clean test -Dheadless.mode=true
gradlew.bat clean test -Dcucumber.filter.tags="@smoke and not @cart"
gradlew.bat clean test -Dcucumber.filter.tags="@security" -Dheadless.mode=true
gradlew.bat clean test -Dparallel.threads=3 -Dheadless.mode=true
```

**PowerShell** (los `-D...` **deben ir entre comillas**; si no, PowerShell parte el valor en el punto y Gradle falla):

```powershell
.\gradlew.bat clean test
.\gradlew.bat clean test "-Dheadless.mode=true"
.\gradlew.bat clean test "-Dcucumber.filter.tags=@smoke and not @cart"
.\gradlew.bat clean test "-Dcucumber.filter.tags=@security" "-Dparallel.threads=3" "-Dheadless.mode=true"
```

### API (`choucair-api-karate`)

**CMD:**

```bat
gradlew.bat clean test
gradlew.bat clean test -Dkarate.options="--tags @smoke"
gradlew.bat clean test -Dkarate.options="--tags @post,@put"
gradlew.bat clean test -Dkarate.options="--tags @security" -Dkarate.threads=1
gradlew.bat clean test -Dkarate.env=qa
```

**PowerShell:**

```powershell
.\gradlew.bat clean test
.\gradlew.bat clean test "-Dkarate.options=--tags @smoke"
.\gradlew.bat clean test "-Dkarate.options=--tags @security" "-Dkarate.threads=1"
.\gradlew.bat clean test "-Dkarate.env=qa"
```

En Karate varios tags separados por coma se combinan con OR (`@post,@put`).

## 7.5 Parámetros y variables de entorno

| Parámetro | Suite | Efecto | Por defecto |
|---|---|---|---|
| `-Dcucumber.filter.tags="<expr>"` | Web | Filtra escenarios por tags de Cucumber (`@smoke`, `@authentication`, `@purchase`, `@cart`, `@security`; combinables con `and`, `or`, `not`) | Todos |
| `-Dheadless.mode=true\|false` | Web | Chrome oculto o visible | `false` |
| `-Dparallel.threads=N` | Web | Escenarios en paralelo con N navegadores (entero >= 1) | `1` (secuencial) |
| `-Dkarate.options="--tags <expr>"` | API | Filtra por tags de Karate (`@smoke`, `@regression`, `@auth`, `@security`, `@get`, `@post`, `@put`, `@patch`, `@delete`, `@e2e`) | Todos |
| `-Dkarate.threads=N` | API | Hilos de Karate | `4` |
| `-Dkarate.env=dev\|qa` | API | Ambiente (ambos apuntan al mismo servicio demo) | `dev` |
| `SAUCE_PASSWORD` / `-Dsauce.password` | Web | Contraseña de SauceDemo; tiene prioridad sobre `credentials.password` de `serenity.conf` | `secret_sauce` (pública) |

### Definir `SAUCE_PASSWORD`

La contraseña de SauceDemo es pública (aparece en <https://www.saucedemo.com>, sección *Password for all users*) y el proyecto la trae por defecto en `serenity.conf`; no necesita definir nada. Si quiere usar otra, defina la variable antes de ejecutar la web (también sirve para provocar un fallo a propósito: con una clave incorrecta los escenarios que inician sesión fallan).

**CMD** (solo para la ventana actual):

```bat
set SAUCE_PASSWORD=otra_clave
gradlew.bat clean test
```

**PowerShell** (solo para la sesión actual):

```powershell
$env:SAUCE_PASSWORD = 'otra_clave'
.\gradlew.bat clean test
```

Para dejarla de forma permanente: `setx SAUCE_PASSWORD "valor"` y abrir una consola nueva. `start.bat` hereda la variable de la consola desde la que se lanza; con doble clic solo la ve si está definida de forma permanente (`setx`).

## 7.6 Pruebas de seguridad (`@security`)

Ambas suites incluyen pruebas de seguridad del login/autenticación con el tag `@security`. El detalle completo (payloads y comportamiento observado) está en el README de cada repositorio:

- **Web** ([README de `choucair-web-screenplay`](https://github.com/sebasmd-projects/choucair-web-screenplay#pruebas-de-seguridad-del-login), feature `login-security.feature`): inyección SQL, XSS, caracteres especiales, unicode y emoji, solo espacios, textos de 500 caracteres, campo contraseña oculto y acceso directo a `/inventory.html` sin sesión. En cada intento se valida el mensaje de error, que el usuario sigue en el login, que no se abrió ningún `alert` y que no se inyectaron elementos en el DOM.
- **API** ([README de `choucair-api-karate`](https://github.com/sebasmd-projects/choucair-api-karate#pruebas-de-seguridad), feature `auth/auth-security.feature`): `POST /auth` con SQLi, XSS, NoSQL, caracteres especiales, unicode, vacíos, texto largo y tipos incorrectos (sin `token` y sin 5xx); `PUT`, `PATCH` y `DELETE` con token inyectado o inválido (403); y XSS almacenado en una reserva (la API responde JSON, pero no sanitiza el texto: riesgo para clientes que lo rendericen como HTML).

Ejecutar solo seguridad:

```bat
start.bat -y --tags @security
```

```bat
rem Web (CMD)
gradlew.bat clean test -Dcucumber.filter.tags="@security" -Dheadless.mode=true
rem API (CMD)
gradlew.bat clean test -Dkarate.options="--tags @security"
```

```powershell
# Web (PowerShell)
.\gradlew.bat clean test "-Dcucumber.filter.tags=@security" "-Dheadless.mode=true"
# API (PowerShell)
.\gradlew.bat clean test "-Dkarate.options=--tags @security"
```

## 7.7 Ejecución en paralelo

Hay dos niveles de paralelismo que se combinan en `start.bat --paralelo`:

| Nivel | Qué hace | Cómo se controla |
|---|---|---|
| Entre suites | API y web corren a la vez en procesos separados, cada una con su log | `--paralelo` en `start.bat` |
| Dentro de la web | N escenarios simultáneos, cada uno con su navegador y su actor | `-Dparallel.threads=N` |
| Dentro de la API | N escenarios Karate simultáneos | `-Dkarate.threads=N` |

Tiempos medidos (modo headless, red normal; varían con la máquina y la red):

| Ejecución | Secuencial | Paralelo |
|---|---|---|
| Web completa (16 escenarios, 34 casos) | ~69 s (1 hilo) | ~35 s (3 hilos) |
| API completa (72 escenarios) | ~28 s (1 hilo) | ~14 s (4 hilos) |
| `start` global (API y luego web vs. ambas a la vez, 3 hilos) | ~77 s | ~40-45 s |

Recomendaciones: use entre 3 y 4 hilos para la web (cada hilo abre un Chrome; más hilos consumen RAM y SauceDemo/Restful-Booker son servicios compartidos que pueden limitar el ritmo). El reporte agregado de Serenity tiene los mismos conteos que en secuencial.

## 7.8 Abrir los reportes

| Suite | Archivo |
|---|---|
| Web (Serenity) | `choucair-web-screenplay\target\site\serenity\index.html` |
| API (Karate) | `choucair-api-karate\build\karate-reports\karate-summary.html` |

Desde la carpeta de cada repo, en **CMD**:

```bat
start target\site\serenity\index.html
start build\karate-reports\karate-summary.html
```

En **PowerShell**:

```powershell
Invoke-Item target\site\serenity\index.html
Invoke-Item build\karate-reports\karate-summary.html
```

`start.bat` abre ambos reportes al terminar (salvo `--no-open`).

## 7.9 Solución de problemas en Windows

| Síntoma | Causa y solución |
|---|---|
| `No se puede cargar el archivo start.ps1 porque la ejecución de scripts está deshabilitada` | La política de ejecución bloquea los `.ps1`. Use `start.bat`, que invoca PowerShell con `-ExecutionPolicy Bypass` solo para esa ejecución (no cambia la configuración del equipo). Si llama a `start.ps1` directamente: `powershell -NoProfile -ExecutionPolicy Bypass -File .\start.ps1 ...` |
| `ERROR: JAVA_HOME is set to an invalid directory` o `JAVA_HOME is not set` (con `gradlew.bat` directo) | Instale Amazon Corretto 21 y apunte `JAVA_HOME` a su carpeta (p. ej. `setx JAVA_HOME "C:\Program Files\Amazon Corretto\jdk21.0.x"`) y abra una consola nueva. Con `start.bat` no hace falta: usa su propia caché de Corretto 21 |
| Gradle intenta descargar un JDK o falla con *toolchain* | Los repos exigen Java 21 de Amazon. Verifique `java -version` (debe decir `Corretto-21`); un OpenJDK u otro vendor no sirve |
| Rutas con espacios (`C:\Users\Juan Perez\...`) | `start.bat` y `gradlew.bat` las soportan, pero entrecomille las rutas en `cd "C:\Users\Juan Perez\proyectos"`. Si algo sigue fallando, clone en una ruta corta sin espacios (p. ej. `C:\dev`) |
| `-Dcucumber.filter.tags=...` o `-Dkarate.options=...` se ignoran o Gradle da `Unknown command-line option '-Dparallel'` | En PowerShell los `-D...` deben ir **entre comillas**: `"-Dparallel.threads=3"` |
| `SessionNotCreatedException` o *This version of ChromeDriver only supports Chrome version...* | Hay un `chromedriver.exe` antiguo en el `PATH` (p. ej. instalado a mano o por otra herramienta) que Selenium usa en lugar de Selenium Manager. Quítelo del `PATH` o elimínelo, y actualice Chrome |
| La web falla en el login de todos los escenarios | Revise que `SAUCE_PASSWORD` no esté definida con un valor incorrecto en su sistema (`echo %SAUCE_PASSWORD%`); bórrela con `set SAUCE_PASSWORD=` |
| Descargas bloqueadas (Corretto, dependencias, Chrome for Testing) detrás de un proxy corporativo | Defina el proxy antes de ejecutar: `set HTTPS_PROXY=http://usuario:clave@proxy:puerto` (CMD) o `$env:HTTPS_PROXY = '...'` (PowerShell), y para Gradle agregue en `%USERPROFILE%\.gradle\gradle.properties`: `systemProp.https.proxyHost=proxy`, `systemProp.https.proxyPort=8080`. Pida a TI que permita `corretto.aws`, `services.gradle.org`, `repo.maven.apache.org` y los dos sitios bajo prueba |
| Antivirus o *Controlled folder access* bloquea la escritura en `target\` o `build\` | Excluya la carpeta del proyecto o clónelo fuera de `Documents`/`Desktop` si OneDrive la sincroniza |
| La web falla de forma intermitente en paralelo | Reduzca los hilos (`--hilos 2`) o ejecute en secuencial (`--secuencial`); revise `logs\web.log` |
| Una suite falló y no entiendo por qué | En modo paralelo, `logs\api.log` y `logs\web.log` guardan la salida completa; el reporte HTML de cada suite detalla el paso fallido |

## 7.10 Linux y macOS (breve)

Mismos flags y mismos comandos; solo cambia la sintaxis de la consola:

```bash
./start.sh                                   # con preguntas
./start.sh -y --headless --paralelo --hilos 3 --no-open
./start.sh -y --tags @security

# Gradle directo (en cada repo)
./gradlew clean test -Dcucumber.filter.tags="@security" -Dparallel.threads=3 -Dheadless.mode=true
./gradlew clean test -Dkarate.options="--tags @security" -Dkarate.threads=4

export SAUCE_PASSWORD='otra_clave'
```

Los reportes se abren con `open` (macOS) o `xdg-open` (Linux) sobre los mismos archivos de 7.8. Sin pantalla (servidor o contenedor) la web se ejecuta en headless automáticamente. En Linux/macOS el script fuerza un locale UTF-8 si el sistema usa POSIX/C, para que Gradle pueda borrar reportes con tildes en el nombre.
