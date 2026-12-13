# 6. Análisis de ROI del reto

Aplicación de la plantilla de ROI vista en el video de seguimiento (sección 4.3) a las dos suites construidas. Los tiempos manuales son **estimaciones** de ejecutar los mismos casos a mano (navegador / Postman); los tiempos automatizados son los medidos en las ejecuciones locales.

## Parámetros

| Parámetro | Web (SauceDemo) | API (Restful-Booker) |
|---|---|---|
| Casos de prueba | 17 | 33 |
| Tiempo manual por caso | 4 min | 3 min |
| Preparación de datos por corrida (manual) | 0,5 h | 0,5 h |
| **Horas manuales por corrida** | **1,63 h** | **2,15 h** |
| Esfuerzo para automatizar | 24 h | 16 h |
| Ejecución automatizada (suite completa) | ~3 min | ~1,5 min |

| Parámetro común | Valor |
|---|---|
| Costo hora analista manual | 30 USD |
| Costo hora automatizador | 50 USD |
| Revisión del reporte por corrida | 0,5 h (analista) |
| Mantenimiento por sprint | 2 h (automatizador) |
| Sprint | 2 semanas |

Total manual por corrida (web + API): **3,78 h ≈ 113 USD**. Inversión inicial de automatización: **40 h = 2.000 USD**.

## Resultado

| Corridas de regresión por sprint | Punto de equilibrio | Tiempo hasta recuperar | ROI a 6 meses |
|---|---|---|---|
| 3 | corrida 31 | ~10 sprints (≈ 5 meses) | **+9 %** |
| 5 | corrida 26 | ~5 sprints (≈ 2,6 meses) | **+66 %** |
| 10 (ejecuciones en el pipeline) | corrida 23 | ~2,3 sprints (≈ 1,1 meses) | **+172 %** |

ROI = (costo manual acumulado − costo automatizado acumulado) / costo automatizado acumulado.

## Lectura

- Con una regresión de solo 3 veces por sprint, la inversión se recupera en unos **5 meses**, en el rango de 4–5 meses que se considera aceptable.
- El ROI crece con la **frecuencia de ejecución**: por eso la suite se integra al pipeline de GitHub Actions, ejecutable bajo demanda con un clic. Una ejecución adicional cuesta casi solo la revisión del reporte.
- Las suites son pequeñas y la aplicación es estable, lo que reduce el mantenimiento. En un proyecto real el mayor riesgo para el ROI es el mantenimiento de scripts frágiles; por eso se priorizaron localizadores `id`/`data-test`, tareas reutilizables y datos generados dinámicamente en la API.
- Se automatizaron solo flujos críticos y repetitivos (login, compra, carrito, CRUD de reservas), siguiendo la regla 80/20: no se buscó cubrir el 100 %.
