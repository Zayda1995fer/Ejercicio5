# Guion de demostración y defensa técnica

**Zayda Fernanda Vargas Vargas** · No. de control 1223100423 · Grupo GIDS6102-E
Gestión del Proceso de Desarrollo de Software · Prof. Enrique Ramírez Ortíz · UTNG, Ingeniería en Desarrollo y Gestión de Software

**Revisión presencial:** viernes 4 de diciembre de 2026 · **Duración sugerida:** 15–20 min.
La rúbrica evalúa el *funcionamiento real, no solo la instalación*. Por eso cada bloque muestra algo ejecutándose.

## Antes de entrar (30 min antes)

- [ ] Abrir **Docker Desktop** y esperar a que diga *Engine running*.
- [ ] Confirmar que los contenedores están arriba:
  ```bash
  docker ps
  ```
  Deben aparecer jenkins, prometheus, grafana, alertmanager y blackbox. Si falta alguno, ejecutar:
  ```bash
  powershell -ExecutionPolicy Bypass -File infra\ansible\ejecutar.ps1
  ```
- [ ] **Despertar Render:** abrir la URL del Cliente y `{api_url}/actuator/health`. El plan gratis tarda cerca de 1 min en despertar.
- [ ] Dejar abiertas estas pestañas:
  1. GitHub (los dos repositorios)
  2. Jenkins http://localhost:8085
  3. SonarCloud
  4. Panel de Render
  5. App desplegada
  6. Grafana http://localhost:3000
  7. Prometheus → Alerts
  8. Alertmanager http://localhost:9093
- [ ] Tener una ejecución reciente y verde de cada job, con k6 incluido.
- [ ] Tener preparado un cambio pequeño en el frontend (por ejemplo, un texto) para hacer push en vivo.

## Bloque 1 · Arquitectura DevOps (6 %) · 2 min

- Mostrar `docs/arquitectura-devops.svg`.
- Explicar el flujo: **commit → CI con compuertas → IaC → despliegue → pruebas en la nube → monitoreo → retroalimentación**.
- Justificar las decisiones:
  - Render: gratis sin tarjeta.
  - PostgreSQL en la nube: no hay MySQL gratis.
  - Infraestructura en el backend: es el componente central.
  - Jenkins en Docker: reproducible, y el de la Práctica 3 queda intacto.

## Bloque 2 · Infraestructura como código (12 %) · 3 min

1. Abrir `infra/terraform/main.tf`. Explicar:
   - El recurso `render_project`: un proyecto propio del ejercicio con su entorno `produccion`.
   - El recurso `render_postgres` (PostgreSQL 17 con TLS).
   - Los dos `render_web_service`, uno por repositorio.
   - La conversión de la cadena de conexión a JDBC.
2. En Jenkins, ejecutar `ejercicio5-devops` con `IAC_ACCION = plan`. Mostrar *"No changes"*: la infraestructura real coincide con el código.
3. Abrir `infra/ansible/site.yml` y explicar que **Terraform aprovisiona la nube y Ansible configura el entorno**, que son alcances distintos.
4. **Reproducibilidad en vivo** (si hay tiempo): ejecutar `ejecutar.ps1`. Al volver a correrlo da el mismo resultado (idempotente).
5. Mostrar que el usuario, las credenciales y los dos jobs de Jenkins **no se crearon a mano**: vienen de `templates/jenkins.yaml.j2` (JCasC).

## Bloque 3 · Despliegue cloud e integración (8 %) · 2 min

1. Panel de Render: la base y los dos servicios en estado *Live*.
2. En la app desplegada: registrarse, iniciar sesión, crear un proyecto y una tarea. Eso prueba **frontend → backend → base**.
3. Mostrar `{api_url}/actuator/health` → `UP`.

## Bloque 4 · CI/CD, calidad y seguridad (10 %) · 4 min

1. **Push en vivo** del cambio pequeño en el frontend.
2. En Jenkins se ve la cadena:
   - `ejercicio5cliente-ci` compila, prueba (JUnit y Jest), analiza (Sonar, Semgrep y Trivy).
   - Después dispara `ejercicio5-devops`, que despliega **ese commit**.
3. Mientras corre, mostrar:
   - Resultados de pruebas y cobertura JaCoCo al 100 %.
   - El Quality Gate en SonarCloud.
   - `semgrep.txt` y `trivy.txt` en los artefactos.
4. Explicar el **hallazgo H-01** (Actuator; corregido y con riesgo aceptado justificado) y **H-02** (falso positivo de reportes generados).
5. Al terminar, recargar la app y ver el cambio publicado.

## Bloque 5 · Monitoreo y observabilidad (7 %) · 2 min

1. Grafana: disponibilidad, throughput, errores, p95, CPU, heap y conexiones a la base.
2. **Provocar una alerta:** suspender el servicio del Cliente en Render (*Suspend*). En unos 2 minutos `ServicioCaido` pasa a *Firing* en Prometheus y en Alertmanager. Reanudar el servicio y ver cómo se resuelve.
3. Registros: etapa *Registros de la aplicación* y `render-logs.txt`, más los logs en el panel de Render.

## Bloque 6 · Evaluación del rendimiento (7 %) · 2 min

1. Abrir el reporte HTML de k6 de la última ejecución (`PRUEBA_CARGA = true`).
2. Leer los números: throughput (req/s), p95, p99, tasa de errores y si se cumplieron los umbrales.
3. En Grafana, los paneles de latencia y throughput **durante** la prueba.
4. Conclusión: comparar local vs nube, el efecto de 0.1 CPU y el arranque en frío, y el cuello de botella.

## Bloque 7 · Fallos y soluciones · 1 min

Contar 2 o 3 incidencias de la bitácora con su ciclo completo (problema → evidencia → diagnóstico → corrección → nueva ejecución):
- La limitación de Terraform con servicios gratuitos.
- El puerto 8080 ocupado.
- El subdominio ajeno en Render.

## Preguntas probables y respuestas

| Pregunta | Respuesta corta |
|---|---|
| ¿Por qué Terraform **y** Ansible? | Terraform aprovisiona recursos de la nube (estado declarativo). Ansible configura software y servicios de forma idempotente. El documento pide cubrir ambos alcances. |
| ¿Dónde está el estado de Terraform? | En el volumen de Jenkins (`/var/jenkins_home/tfstate`), fuera del repositorio porque contiene la contraseña de la base. |
| ¿Cómo protegen los secretos? | `secrets.yml` ignorado por git y credenciales de Jenkins enmascaradas. La app lee variables de entorno. Trivy y Semgrep buscan secretos en cada build. |
| ¿Qué pasa si falla una prueba? | El pipeline se detiene y **no se despliega**. Las compuertas son pruebas, Quality Gate y Trivy CRÍTICO. |
| ¿Por qué no `auto_deploy` de Render? | Porque desplegaría aunque fallen las pruebas. Jenkins solo despliega lo validado. |
| ¿Por qué PostgreSQL si local es MariaDB? | No hay MySQL gratis. JPA abstrae el dialecto y las consultas son SQL estándar. Lo comprobé con Newman 57/57. |
| ¿Cómo se monitorea la nube desde tu PC? | Prometheus consulta `/actuator/prometheus` por HTTPS y Blackbox sondea como un usuario. |
| ¿Por qué no trazas? | Son dos servicios síncronos sin colas: las métricas por endpoint (p95 por URI) y los logs bastan. El documento las pide "cuando sean aplicables". |
| ¿Qué limitaciones tiene? | Plan gratuito (CPU y arranque en frío), monitoreo local, H-03 (contraseñas en texto plano) y H-04 (API sin autenticación). |
| ¿Qué mejorarías? | BCrypt + Spring Security, comprimir los recursos del frontend, backend remoto para el estado de Terraform y alertas a correo o Slack. |

## Guion hablado: qué decir en cada bloque

**Apertura (30 s):** "Mi proyecto es el administrador de proyectos Ejercicio5. Implementé un circuito DevOps completo: cada push pasa por pruebas, calidad y seguridad; si todo pasa, Terraform y Jenkins lo despliegan en Render, y Prometheus y Grafana lo monitorean. Todo lo que voy a mostrar son ejecuciones reales."

**Bloque 1 · Arquitectura:** "Tengo dos repositorios: el backend, donde también vive la infraestructura, y el frontend. Jenkins corre en Docker en el puerto 8085. La nube es Render: la API, el cliente y una base PostgreSQL 17 con TLS. El monitoreo corre en mi equipo y consulta la nube por HTTPS."

**Bloque 2 · IaC:** "Terraform creó en un solo apply los 4 recursos: el proyecto, la base y los dos servicios (build #11, 'Resources: 4 added'). Ahora el plan dice 'No changes': la nube coincide con el código. Ansible configura Jenkins, Prometheus, Grafana y Alertmanager; los usuarios, credenciales y jobs de Jenkins no se crearon a mano, vienen de JCasC."

**Bloque 3 · Despliegue:** "La API responde UP en /actuator/health y el cliente consume la API desplegada. Lo verifica Newman en cada build: 57 de 57 aserciones contra Render, con 380 ms de promedio."

**Bloque 4 · CI/CD:** "El pipeline del backend tiene estas etapas: compilar y probar con JaCoCo al 100 % (63 pruebas), SonarCloud con Quality Gate aprobado, Semgrep sin hallazgos graves, Trivy sin vulnerabilidades en dependencias, Terraform, despliegue, Newman, k6 y registros. Si una compuerta falla no se despliega: los builds rojos que se ven nunca llegaron a Render. SonarCloud me encontró un XSS real en el frontend y lo corregí cambiando innerHTML por textContent."

**Bloque 5 · Monitoreo:** "Grafana muestra disponibilidad, uptime, throughput, errores, latencia p95/p99, CPU, memoria, conexiones a la base y builds. Tengo 6 reglas de alerta; por ejemplo PipelineFallido se activó con los builds fallidos y llegó a Alertmanager. Los registros de Render se descargan en cada build."

**Bloque 6 · Rendimiento:** "Con k6 y 10 usuarios durante 2 minutos: 1 483 peticiones, 0 % de errores, p95 de 390 ms y checks al 100 %; se cumplen todos los umbrales. En local el p95 era 35 ms; la diferencia es la red y el plan gratuito con 0.1 CPU, que es el cuello de botella."

**Bloque 7 · Fallos:** "Tuve 16 incidencias documentadas. Tres ejemplos: la API key de Render era de solo lectura y Terraform no podía crear nada; el reloj de Windows iba 63 segundos adelantado y hacía fallar Newman y SonarCloud; y el frontend salía sin imágenes porque nunca se versionaron, así que las agregué y comprimí los videos de 80 MB."

**Cierre (20 s):** "Como mejoras: BCrypt y Spring Security para las contraseñas, estado remoto de Terraform y alertas por correo. Gracias."
