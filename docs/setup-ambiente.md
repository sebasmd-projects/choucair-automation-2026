# Configuración del ambiente

Stack: **Amazon Corretto 21** · **Git** · **IntelliJ IDEA** · **Gradle 9.3.1** (wrapper).

> **Camino rápido:** con `./start.sh` (Linux/macOS) o `start.bat` (Windows) en la raíz del repo índice solo se necesita **Git**. El script descarga Corretto 21 portable a `~/.choucair/jdk` si no hay un Amazon Corretto 21 instalado (otros JDK se ignoran), Gradle lo aporta el wrapper y Chrome lo descarga Selenium Manager si falta. Las secciones siguientes son para la instalación manual o el trabajo en IntelliJ.

> Corretto 21 cumple el requisito "Java 11 o superior" y es necesario porque Gradle 9 solo se ejecuta sobre JVM 17+.

## 1. Amazon Corretto 21

### Windows
1. Descargar el instalador `.msi` x64: <https://corretto.aws/downloads/latest/amazon-corretto-21-x64-windows-jdk.msi>
2. Instalar con las opciones por defecto (configura `JAVA_HOME` y `PATH`).
3. Verificar en una terminal nueva:

```powershell
java -version
```

Debe mostrar `Corretto-21...`.

### macOS
```bash
brew install --cask corretto@21
```

### Linux (Debian/Ubuntu)
```bash
wget -O - https://apt.corretto.aws/corretto.key | sudo gpg --dearmor -o /usr/share/keyrings/corretto-keyring.gpg
```
```bash
echo "deb [signed-by=/usr/share/keyrings/corretto-keyring.gpg] https://apt.corretto.aws stable main" | sudo tee /etc/apt/sources.list.d/corretto.list
```
```bash
sudo apt-get update && sudo apt-get install -y java-21-amazon-corretto-jdk
```

## 2. Git

- Windows: <https://git-scm.com/download/win> (dejar "Checkout as-is, commit Unix-style line endings" o `core.autocrlf=input`).
- macOS: `brew install git` · Linux: `sudo apt-get install -y git`.

Configurar la identidad (los commits van **solo** a nombre del autor):

```bash
git config --global user.name "Sebastian Morales"
```
```bash
git config --global user.email "<tu-correo-de-github>"
```

## 3. Gradle 9.3.1

Cada repositorio incluye el **Gradle Wrapper** fijado a 9.3.1, por lo que no es obligatorio instalar Gradle: `./gradlew` (Linux/macOS) o `gradlew.bat` (Windows) lo descarga automáticamente.

Instalación global opcional:

- Windows: `choco install gradle --version=9.3.1` o `scoop install gradle`.
- macOS: `brew install gradle` · Linux: `sdk install gradle 9.3.1` (SDKMAN).

```bash
gradle --version
```

## 4. IntelliJ IDEA

1. Instalar IntelliJ IDEA Community o Ultimate (<https://www.jetbrains.com/idea/download/>) o con JetBrains Toolbox.
2. Plugins (Settings → Plugins): **Gherkin**, **Cucumber for Java**; opcional **Karate** para el repo de APIs.
3. `File → Open…` y seleccionar la carpeta del repositorio (la que contiene `build.gradle`); IntelliJ lo importa como proyecto Gradle.
4. `File → Project Structure → SDK`: elegir **Corretto 21** (si no aparece: *Add SDK → Download JDK → Amazon Corretto 21*).
5. `Settings → Build, Execution, Deployment → Build Tools → Gradle`: *Gradle JVM* = Project SDK (Corretto 21); *Build and run using* = Gradle.
6. Las configuraciones de ejecución compartidas aparecen solas desde la carpeta `.run/` de cada repo.

## 5. Clonar y ejecutar

```bash
git clone https://github.com/sebasmd-projects/choucair-web-screenplay.git
```
```bash
git clone https://github.com/sebasmd-projects/choucair-api-karate.git
```

Web (Serenity + Screenplay, requiere Google Chrome):

```bash
cd choucair-web-screenplay && ./gradlew clean test aggregate
```

API (Karate):

```bash
cd choucair-api-karate && ./gradlew clean test
```

En Windows usar `gradlew.bat` en lugar de `./gradlew`.
