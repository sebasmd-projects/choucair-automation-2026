#!/usr/bin/env bash
# Crea y publica los tags de versión de los tres repositorios del reto.
# Uso: ejecutar desde una carpeta que contenga los tres clones.
set -euo pipefail

cd "choucair-automation-2026" && git fetch origin --quiet
git tag -a v0.1.0 5d920dce08a73d380d027afbca6c953cfacedc14 -m "0.1.0 Planeación: resumen, alcance y plan del reto" 2>/dev/null || true
git tag -a v0.2.0 6e339276bd46dc72605a49d2bc23c5e85c82261c -m "0.2.0 Ambiente: guía Corretto 21, Git, IntelliJ y Gradle 9.3.1" 2>/dev/null || true
git tag -a v0.3.0 f9fcb5914957117f7d996d2bb153d10695010afb -m "0.3.0 Pipeline orquestador: ejecuta web y API desde GitHub Actions" 2>/dev/null || true
git tag -a v0.4.0 9b3288b07efc0e419c8489ba31ac69d33faac981 -m "0.4.0 Videos y ROI: resumen de seguimiento y análisis de retorno" 2>/dev/null || true
git tag -a v1.0.0 614f4daaefa32481d1954e3911fc952eb0744158 -m "1.0.0 Retroalimentación: resultados, evidencias y lecciones" 2>/dev/null || true
git tag -a v1.0.1 453e703e003d2290e7d035183214f3db18f92b76 -m "1.0.1 Rama principal: publicación en main y tags por hash" 2>/dev/null || true
git push origin --tags && cd ..

cd "choucair-web-screenplay" && git fetch origin --quiet
git tag -a v0.1.0 13e34eaea87d236ad14e8d01236ed2e67392c98e -m "0.1.0 Estructura base: Gradle 9.3.1, Corretto 21 y Serenity BDD" 2>/dev/null || true
git tag -a v0.2.0 dcf0ff173ec078059eafc7d94e6b84f24c860123 -m "0.2.0 Autenticación: flujo de login y logout con Screenplay" 2>/dev/null || true
git tag -a v0.3.0 841dcf114b7a08efcba10ad6c9d452badc327270 -m "0.3.0 Compra completa: flujo E2E de checkout" 2>/dev/null || true
git tag -a v0.4.0 a48d425e1036ddc22b67469a379055fb1c0d69a4 -m "0.4.0 Carrito: agregar, eliminar y ordenar productos" 2>/dev/null || true
git tag -a v0.5.0 f9f9595594cdfc9d1d9214f85cdde31bc5ac1736 -m "0.5.0 Integración continua: workflow de GitHub Actions" 2>/dev/null || true
git tag -a v1.0.0 ebefe940455d3c3442549b49a7e8f0dff8cc9013 -m "1.0.0 Entrega: README, configuraciones IntelliJ y evidencias" 2>/dev/null || true
git tag -a v1.1.0 39105c128f330083013bd16ad5ba365b0dd7e818 -m "1.1.0 Buenas prácticas: precondiciones, dependencias y pipeline parametrizado" 2>/dev/null || true
git tag -a v1.2.0 4c3d6e2e287cfab66c520d357326ae8f83216a45 -m "1.2.0 Inicio rápido: clonar, abrir en IntelliJ y ejecutar" 2>/dev/null || true
git push origin --tags && cd ..

cd "choucair-api-karate" && git fetch origin --quiet
git tag -a v0.1.0 b0b3efcc325aa67d8a6d39a92e02910ba47a3563 -m "0.1.0 Estructura base" 2>/dev/null || true
git tag -a v0.2.0 45a06e5010d46a39bf307056ccbe33aa9cfaba4b -m "0.2.0 Autenticacion y consultas" 2>/dev/null || true
git tag -a v0.3.0 cbc6d79e54f56285baf359a364edb9a9b9dc84fc -m "0.3.0 Creacion de reservas" 2>/dev/null || true
git tag -a v0.4.0 ab3659b3057c8bed5d8159c6087d205af922e888 -m "0.4.0 Actualizacion y eliminacion" 2>/dev/null || true
git tag -a v0.5.0 ae8aaf73e12267f84ad1680e619f2c2ff6832031 -m "0.5.0 Integracion continua" 2>/dev/null || true
git tag -a v1.0.0 1bbb3f0a1002041333a60a5529da91b2206ae134 -m "1.0.0 Entrega" 2>/dev/null || true
git tag -a v1.0.1 371a06e6406fa93cf9bd75b7078b005ce2ee4c50 -m "1.0.1 CI" 2>/dev/null || true
git tag -a v1.1.0 f1165cf4ad8455119349c7e557da4f74e5499c8e -m "1.1.0" 2>/dev/null || true
git tag -a v1.2.0 1e9b35722c6c73cad87e1ec67cab5082a20d3060 -m "1.2.0" 2>/dev/null || true
git push origin --tags && cd ..
