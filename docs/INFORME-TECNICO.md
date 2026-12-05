# Informe técnico · Circuito DevOps con IaC y despliegue cloud

| Dato | Valor |
|---|---|
| **Institución** | Universidad Tecnológica del Norte de Guanajuato (UTNG) |
| **Carrera** | Ingeniería en Desarrollo y Gestión de Software |
| **Materia** | Gestión del Proceso de Desarrollo de Software |
| **Unidad** | III · Proceso de liberación y monitoreo |
| **Evaluación** | Proyecto integrador · Circuito DevOps con IaC y despliegue cloud |
| **Profesor** | Enrique Ramírez Ortíz |
| **Estudiante** | Zayda Fernanda Vargas Vargas |
| **Número de control** | 1223100423 |
| **Grupo** | GIDS6102-E |
| **Proyecto** | Ejercicio5 · Administrador de proyectos |
| **Repositorios** | https://github.com/Zayda1995fer/Ejercicio5 (backend e infraestructura) · https://github.com/Zayda1995fer/Ejercicio5Cliente (frontend) |
| **Fecha de entrega** | 7 de diciembre de 2026 |

> Todos los resultados de este informe son de ejecuciones reales del 4 de diciembre de 2026 (Jenkins 8085, builds #11, #15, #16 y #18 del job `ejercicio5-devops`). Las capturas están en `docs/capturas/`.

## 1. Objetivo

Diseñar, implementar y demostrar un circuito DevOps funcional para el administrador de proyectos.
El circuito cubre:
- Control de versiones.
- CI/CD con pruebas, cobertura, calidad y seguridad.
- Infraestructura como código (aprovisionamiento y configuración).
- Despliegue en un servicio cloud.
- Monitoreo y observabilidad.
- Evaluación del rendimiento.

## 2. Alcance

**Incluye:**
- La API REST (`Ejercicio5`), la interfaz web (`Ejercicio5Cliente`) y la base de datos.
- Dos pipelines en Jenkins.
- Aprovisionamiento en Render con Terraform.
- Configuración del entorno DevOps con Ansible.
- Monitoreo con Prometheus, Grafana y Alertmanager.
- Pruebas de API con Postman/Newman y de carga con k6.

**No incluye:**
- Autenticación robusta de la aplicación (ver H-03 y H-04).
- Alta disponibilidad.
- Trazas distribuidas: el sistema tiene dos servicios síncronos y el plan gratuito no las ofrece. Se justifica en la sección 9.

## 3. Tecnologías seleccionadas y justificación

| Capacidad | Herramienta | Justificación |
|---|---|---|
| Versionado | Git + GitHub (2 repositorios) | Se conserva la separación backend/frontend. La infraestructura vive en el backend, que es el componente central. |
| CI/CD | Jenkins LTS (Docker) | Pipelines declarativos versionados (`Jenkinsfile.devops`). Jenkins se configura como código (JCasC) y el CI del frontend dispara el despliegue. |
| Pruebas y cobertura | JUnit 5 + Surefire, JaCoCo, Jest | JaCoCo exige 100 % de líneas y ramas (regla `check`). |
| Calidad | SonarCloud | Gratis para repositorios públicos, con Quality Gate bloqueante en el pipeline. |
| SAST | Semgrep | Reglas OWASP Top 10, Java, JavaScript, secretos, Dockerfile y Terraform. |
| SCA y secretos | Trivy | Dependencias, secretos y configuración incorrecta. Falla con vulnerabilidades CRÍTICAS corregibles. |
| IaC: aprovisionamiento | Terraform + `render-oss/render` 1.9 | Declarativo y reproducible. Crea la base y los dos servicios en Render. |
| IaC: configuración | Ansible (en contenedor) | Idempotente. Configura Jenkins, Prometheus, Alertmanager, Blackbox y Grafana. Cubre la configuración que Terraform no hace. |
| Nube | Render (plan gratuito) | Gratis sin tarjeta ni correo institucional: servicios Docker con HTTPS y PostgreSQL administrado con TLS. |
| Monitoreo | Prometheus, Grafana, Alertmanager, Blackbox exporter | Métricas de Spring Boot Actuator, disponibilidad externa, tablero y reglas de alerta. |
| Rendimiento | k6 | Escenario programable con umbrales de p95, p99, errores y throughput, que exporta a Prometheus. |

**Decisiones y alternativas descartadas:**

| Decisión | Alternativas | Motivo |
|---|---|---|
| Render como nube | Azure for Students, AWS Free Tier, Aiven | Azure pide correo institucional y AWS pide tarjeta. Aiven cerró MySQL gratis a servicios nuevos (6/11/2026). |
| PostgreSQL en la nube (MariaDB en local) | Mantener MariaDB | Render no ofrece MySQL/MariaDB gratis. JPA y las consultas nativas usan SQL estándar, así que no cambia el código: el driver se elige por `DB_URL`. |
| Infraestructura en el repositorio del backend | Monorepo; tercer repositorio de infraestructura | Conserva los repositorios existentes sin crear uno nuevo. El backend es el componente central (base y API). |
| Despliegue por API de Render desde Jenkins | `auto_deploy` de Render | Solo se despliega si pasan pruebas, Quality Gate y seguridad: entrega continua con compuertas. |
| Jenkins en Docker (puerto 8085) | Reutilizar el Jenkins de Windows | El de Windows conserva la Práctica 3 intacta. El nuevo es reproducible y se configura con Ansible + JCasC. |

## 4. Arquitectura y flujo

![Arquitectura DevOps](arquitectura-devops.svg)

**Componentes y conexiones:**

| Componente | Conecta con | Protocolo / mecanismo |
|---|---|---|
| GitHub (2 repositorios) | Jenkins | Poll SCM cada 5 min |
| Job `ejercicio5cliente-ci` | SonarCloud, job `ejercicio5-devops` | HTTPS (scanner), `build job` con el commit validado |
| Job `ejercicio5-devops` | SonarCloud, API de Render, servicios desplegados | HTTPS (scanner, Terraform, API REST de Render, Newman, k6) |
| Cliente web (Render) | API REST (Render) | HTTPS (`GESTOR_API_URL`) |
| API REST (Render) | PostgreSQL 17 (Render) | JDBC con TLS (`sslmode=require`) |
| Prometheus | API, Cliente, Blackbox, Jenkins | HTTPS `/actuator/prometheus`, sondeo `/probe`, `/prometheus/` |
| Grafana / Alertmanager | Prometheus | Consultas PromQL / envío de alertas |

**Flujo desde el repositorio hasta la retroalimentación:**
1. Push a `main` en cualquiera de los repositorios.
2. CI del repositorio:
   - Compilación.
   - Pruebas: JUnit, más Jest en el frontend.
   - Cobertura JaCoCo al 100 %.
   - SonarCloud.
   - Semgrep.
   - Trivy.
3. Si falla cualquier compuerta, el pipeline se detiene y **no se despliega**.
4. `terraform plan` (o `apply`) sobre Render con el estado guardado en Jenkins.
5. Despliegue del commit validado por la API de Render y espera hasta que quede `live`.
6. Verificación de salud y pruebas funcionales de la API desplegada (Newman).
7. Prueba de carga controlada (k6) con métricas enviadas a Prometheus.
8. Monitoreo continuo: disponibilidad, errores, latencia, CPU y memoria. Las alertas retroalimentan al equipo.

## 5. Código fuente, IaC e instrucciones de reproducción

| Archivo | Qué hace |
|---|---|
| `infra/terraform/main.tf` | `render_project` (proyecto "Ejercicio5 - Administrador de proyectos", entorno `produccion`) que agrupa: `render_postgres` (PostgreSQL 17, TLS) y dos `render_web_service` (API desde `Ejercicio5`, Cliente desde `Ejercicio5Cliente`). La cadena de conexión se convierte a JDBC. |
| `infra/terraform/outputs.tf` | URL públicas e ID de los servicios, que usa Jenkins |
| `infra/ansible/site.yml` | Red Docker, imagen de Jenkins, JCasC, Prometheus, Alertmanager, Blackbox, Grafana y contraseña de Grafana |
| `infra/ansible/templates/jenkins.yaml.j2` | Usuario admin, 3 credenciales y los 2 jobs (Job DSL) |
| `infra/jenkins/Dockerfile` | Jenkins LTS con JDK 21, Maven 3.9, Terraform 1.9, Docker CLI y 82 plugins |
| `infra/monitoring/` | Reglas de alerta, Alertmanager, Blackbox y tablero de Grafana |
| `Jenkinsfile.devops` (en cada repositorio) | Pipelines del proyecto integrador |

**Reproducción:** [GUIA-CONFIGURACION.md](GUIA-CONFIGURACION.md).
**Configuración segura:**
- Secretos solo en `secrets.yml` (ignorado por git) y en las credenciales de Jenkins.
- La aplicación lee `DB_URL`, `DB_USER` y `DB_PASSWORD` de variables de entorno.

**Evidencia de reproducibilidad** (25/11/2026):
- `terraform validate` exitoso con `render-oss/render v1.9.1`.
- `ansible-playbook site.yml`: 14 tareas OK, 0 fallidas. Levanta Jenkins con los jobs y credenciales creados por código, Grafana con su tablero y Prometheus con sus 6 reglas.
- Si se ejecuta de nuevo, el resultado es el mismo (idempotente).

## 6. Servicio cloud y verificación

| Elemento | Verificación | Evidencia |
|---|---|---|
| Frontend | `GET {cliente_url}/login` → 200 (HTML) | Captura de la interfaz y log de Newman |
| Backend | `GET {api_url}/actuator/health` → `{"status":"UP"}` | Log de Newman |
| Base de datos | Alta y consulta de proyecto, tarea y comentario por la API (Newman, carpeta 03) y por la interfaz | `newman.json` y captura del panel de Render |
| Integración | El Cliente consulta la API desplegada (`GESTOR_API_URL`) | Captura del inicio de sesión y del listado de proyectos |

**Recursos creados por Terraform** (build #11, `Apply complete! Resources: 4 added`):

| Recurso | ID | URL / dato |
|---|---|---|
| Proyecto "Ejercicio5 - Administrador de proyectos" (entorno `produccion`) | `prj-dc9gin7avr4c73b8drlg` | — |
| PostgreSQL 17 (plan free, TLS) | `dpg-dc9ginjrjlhs7386bj9g-a` | Solo accesible con `sslmode=require` |
| API REST | `srv-dc9gj929lscs739bqfgg` | https://admin-proyectos-zayda-api.onrender.com |
| Cliente web | `srv-dc9gjb59fdbs7388ba40` | https://admin-proyectos-zayda-cliente.onrender.com |

**Verificación real:** `/actuator/health` → `{"status":"UP"}`; el Cliente responde HTTP 200; Newman contra la nube **57/57 aserciones** (21 peticiones, 380 ms promedio, build #16). En builds posteriores `terraform plan` responde *No changes*: la nube coincide con el código.

![Terraform apply en Jenkins](capturas/12-terraform-apply-build11.png)

![Terraform plan sin cambios](capturas/10-terraform-plan-sin-cambios.png)

![Salud de la API en Render](capturas/31-api-health-render.png)

![Cliente desplegado en Render: página de inicio](capturas/30-app-login-render.png)

![Cliente desplegado en Render: inicio de sesión](capturas/32-app-pantalla-login-render.png)

## 7. Reportes

### 7.1 Pruebas y cobertura (Jenkins, build #18 del backend)

| Componente | Pruebas | Resultado | Cobertura |
|---|---|---|---|
| Backend (JUnit 5 + Surefire) | 63 | 63 OK | JaCoCo: 100 % líneas y ramas |
| Frontend (JUnit 5 + Surefire) | 32 | 32 OK | JaCoCo: 100 % líneas y ramas |
| Frontend JS (Jest) | 20 | 20 OK | 100 % sentencias, ramas, funciones y líneas |
| API (Postman/Newman, contra Render) | 21 peticiones · 57 aserciones | 57 OK | — |

![Etapas del pipeline del backend en Jenkins](capturas/02-jenkins-backend-etapas.png)

![Resultados de JUnit y Newman](capturas/04-jenkins-pruebas-junit-newman.png)

![Cobertura JaCoCo al 100 %](capturas/05-jenkins-cobertura-jacoco.png)

**Exclusiones justificadas:**
- Las clases `*Application` solo ejecutan `SpringApplication.run`.
- Las librerías minificadas de terceros (Bootstrap, jQuery, Popper) no son código del equipo.

### 7.2 Calidad y seguridad

| ID | Herramienta | Hallazgo | Clasificación | Tratamiento |
|---|---|---|---|---|
| H-01 | Semgrep `spring-actuator-dangerous-endpoints-enabled` | Actuator expone `health,info,prometheus` | Media | **Corregido:** se quitó `info`. `prometheus` queda como riesgo aceptado: solo métricas, sin `env`, `heapdump` ni `loggers`, y `health` sin detalles. |
| H-02 | Semgrep `plaintext-http-link` (40) | Enlaces `http://` en reportes HTML de JaCoCo | **Falso positivo** | Son reportes generados. Se excluyen del análisis. |
| H-03 | Revisión manual | Contraseñas de usuario en texto plano; `/getUsuarioLogin` las devuelve | Alta | Pendiente: BCrypt y `@JsonProperty(access = WRITE_ONLY)`. Requiere migrar los usuarios existentes. |
| H-04 | Revisión manual | La API no tiene autenticación ni autorización por endpoint | Alta | Pendiente; se documenta como limitación |
| H-05 | Revisión manual | Datos personales reales en el script SQL, plantillas y pruebas | Alta (privacidad) | **Corregido:** datos ficticios `@ejemplo.test`. Siguen en el historial anterior de los repositorios. |
| H-06 | Revisión manual | Registros de caída de la JVM (`hs_err_pid*.log`) versionados | Baja | **Corregido:** se eliminaron y se agregaron a `.gitignore`. |
| H-07 | SonarCloud (frontend) `jssecurity:S5696` (4) | DOM XSS: `innerHTML` con datos del usuario en `proyecto.js` | Alta | **Corregido:** `textContent` en lugar de `innerHTML` |
| H-08 | SonarCloud (frontend) `Web:S5725` (2) | Hojas de estilo de CDN sin `integrity` | Media | **Corregido:** SRI (`sha384`) y `crossorigin="anonymous"` |
| H-09 | SonarCloud (backend) `secrets:S6698` | "Contraseña de PostgreSQL" en `main.tf:38` | **Falso positivo** | Es la expresión regular que separa la cadena de conexión; no hay contraseña en el código |
| H-10 | SonarCloud (backend) `ansible:S6429/S6433/S2612`, `docker:S6471/S8541` | Socket de Docker montado en Jenkins, archivos 0644, imagen de Ansible como root | Media | **Riesgo aceptado:** entorno local de laboratorio; Jenkins necesita Docker para ejecutar Sonar, Semgrep, Trivy y k6 en contenedores |
| H-11 | SonarCloud (frontend) 83 bugs | Accesibilidad e HTML: ids duplicados (`imagenes` ×42), inputs sin `label`, falta `lang`/`DOCTYPE` | Baja | Pendiente: deuda heredada de las plantillas; no bloquea el Quality Gate (código nuevo) |
| — | SonarCloud | **Quality Gate PASSED** en los dos proyectos · backend: 0 bugs, 1 code smell, 0 % duplicación · frontend: 7 code smells, 3.3 % duplicación | — | Captura del resumen de los dos proyectos |
| — | Trivy | **0 vulnerabilidades** en dependencias (Maven y npm), 0 secretos; 3 avisos de configuración en Dockerfiles (sin `USER` y sin `HEALTHCHECK`) | Baja | Compuerta: CRÍTICAS corregibles = 0 (pasa) |
| — | Semgrep | 1 hallazgo (H-01, riesgo aceptado), 0 de severidad ERROR | — | `semgrep.txt` |

**Nota sobre la cobertura en SonarCloud:** SonarCloud cambió su alcance y ahora ignora `sonar.sources`/`sonar.tests`, por lo que contaba las clases de prueba como código (43.6 % y 22.6 %). Se agregaron `src/test/**`, `rendimiento/**` y `pruebas-js/**` a `sonar.coverage.exclusions`. La compuerta de 100 % se aplica con JaCoCo en Maven.

![SonarCloud backend](capturas/40-sonarcloud-backend.png)

![SonarCloud frontend](capturas/41-sonarcloud-frontend.png)

![Semgrep](capturas/08-semgrep-txt.png)

![Trivy](capturas/09-trivy-txt.png)

### 7.3 Monitoreo y observabilidad

| Requisito | Implementación |
|---|---|
| Métricas | Micrometer en `/actuator/prometheus` (HTTP, JVM, HikariCP, proceso), recolectadas cada 30 s |
| Disponibilidad | Blackbox exporter sondea por HTTPS `/actuator/health` de la API y `/` del Cliente |
| Tablero | Grafana con 13 paneles: disponibilidad, uptime, alertas activas, throughput, errores 4xx/5xx, p50/p95/p99, p95 por endpoint, CPU, heap, HikariCP, hilos/GC y builds de Jenkins |
| Alertas | `ServicioCaido`, `TasaErrores5xxAlta`, `LatenciaP95Alta`, `MemoriaHeapAlta`, `CPUAlta` y `PipelineFallido`, enviadas a Alertmanager |
| Registros | Consola de Jenkins por etapa y registros de Render descargados por API en cada build (`reportes/render-logs.txt`) |
| Trazas | No aplican: dos servicios síncronos sin cola ni procesos asíncronos (ver alcance) |

**Evidencia real:** Prometheus tiene 6 destinos `up` (API y Cliente en Render, sondeos Blackbox, Jenkins y Prometheus). Grafana muestra los dos servicios *ARRIBA* con 100 % de uptime, el pico de throughput de la prueba k6 y la latencia. La alerta `PipelineFallido` se activó (*firing*) por los builds fallidos y llegó a Alertmanager.

![Tablero de Grafana](capturas/20-grafana-tablero.png)

![Destinos de Prometheus](capturas/21-prometheus-targets.png)

![Alertas en Prometheus](capturas/22-prometheus-alertas.png)

![Alertmanager](capturas/23-alertmanager.png)

![Registros de Render descargados por Jenkins](capturas/11-render-logs.png)

### 7.4 Evaluación del rendimiento

**Escenario** (`rendimiento/k6-admin-proyectos.js`). Cada usuario virtual hace lo siguiente:
1. Lista proyectos.
2. Consulta un proyecto y sus tareas.
3. Revisa la salud del servicio.
4. Espera de 1 a 2 s.

**Perfil de carga:** subida de 30 s, carga sostenida y bajada de 20 s.

**Umbrales:** `http_req_failed < 2 %`, `p95 < 1.5 s`, `p99 < 3 s`, `checks > 98 %`.

**Seguridad de la prueba:** solo contra el despliegue propio, con 10 usuarios virtuales máximo.

| Entorno | VUs | Peticiones | Throughput | p95 | Errores | Umbrales |
|---|---|---|---|---|---|---|
| Local (validación del script, 24/11/2026) | 3 | 175 | 17.1 req/s | 35.3 ms | 0 % | Cumplidos |
| Render plan gratuito (4/12/2026) | 10 | 1 483 | 8.6 req/s | 390 ms | 0 % | Cumplidos (checks 100 %) |

**Análisis:**
- **Local vs nube:** el p95 sube de 35 ms a 390 ms. La diferencia es la red (México → Ohio, TLS) y el plan gratuito con 0.1 CPU.
- **Throughput:** 8.6 req/s limitado por el *think time* de 1–2 s de cada usuario; no hubo errores ni saturación.
- **Cuello de botella:** la CPU del contenedor (picos de p99 de 757 ms y máximo de 1.3 s cuando el GC y la CPU compartida coinciden). El pool HikariCP (3 conexiones) nunca tuvo peticiones en espera.
- **Arranque en frío:** tras 15 min sin tráfico la primera petición tarda cerca de 1 min; por eso la demo empieza despertando los servicios.
- **Conclusión:** con 10 usuarios el sistema cumple todos los umbrales (p95 < 1.5 s, errores < 2 %). Para más carga habría que subir de plan (más CPU) antes que tocar la base.

![Latencia p95 de k6 en Prometheus](capturas/24-prometheus-k6-p95.png)

## 8. Bitácora de incidencias

| # | Problema | Evidencia | Diagnóstico | Corrección | Nueva ejecución y resultado |
|---|---|---|---|---|---|
| 1 | Sin nube gratuita con MySQL | Aiven anuncia el cierre de MySQL gratis (6/11/2026) | Ningún proveedor gratis sin tarjeta ofrece MySQL/MariaDB | La nube usa PostgreSQL; el driver se elige por URL y la conexión viene de variables | API con PostgreSQL/H2 (modo PostgreSQL); Newman 57/57 |
| 2 | Terraform no puede **actualizar** servicios gratuitos | Issue `render-oss/terraform-provider-render#80` | La API de Render rechaza `maintenance_mode` en servicios gratis | Terraform crea (`ignore_changes = all`); Jenkins despliega por API; los cambios de configuración se hacen con `-replace` | `terraform validate` exitoso |
| 3 | `docker build` falla: `./mvnw: not found` | Exit code 127 | `mvnw` con fin de línea CRLF de Windows | Imagen oficial `maven:3.9.9` y `.gitattributes` (`mvnw eol=lf`) | Imágenes de la API y el Cliente construidas |
| 4 | Ansible no puede crear el contenedor de Jenkins | Error de Docker en el montaje | La ruta `C:/...` rompe el formato `origen:destino:modo` de `volumes` | Montajes con `mounts` (`type: bind`) | Jenkins creado |
| 5 | El puerto 8080 está ocupado | `bind: An attempt was made to access a socket…` | El Jenkins de Windows de la Práctica 3 usa el 8080 | Jenkins del proyecto en el **8085**; el de Windows no se modifica | 14/14 tareas OK |
| 6 | Prometheus consultaba un servicio ajeno | El destino `admin-proyectos-cliente.onrender.com` respondía | Los subdominios de Render son globales y ese nombre ya existía | Prefijo `admin-proyectos-zayda`; solo se monitorean URL de `terraform output` | Sin destinos ajenos |
| 7 | La contraseña de Grafana no se actualizaba | Login rechazado tras cambiar `secrets.yml` | `GF_SECURITY_ADMIN_PASSWORD` solo aplica al crear el volumen | Ansible la fija con `grafana cli admin reset-admin-password` | Login correcto |
| 8 | Datos personales y registros de la JVM publicados | Revisión de los repositorios | El repositorio es público (requisito de SonarCloud gratis) | Anonimización y limpieza (H-05, H-06) | JUnit 63/63 y 32/32, Jest 20/20 |
| 9 | Hallazgo de Semgrep en Actuator y 40 falsos positivos | Reporte de Semgrep | Ver H-01 y H-02 | Ver H-01 y H-02 | Semgrep en el pipeline: 1 hallazgo, 0 ERROR |
| 10 | Terraform no podía crear nada en Render | `Your API key lacks required permissions (projects.read_write)` | La API key de Render era de solo lectura | Se editaron los permisos de la llave a lectura y escritura | Build #11: `Apply complete! Resources: 4 added` |
| 11 | El despliegue no encontraba el id del deploy | `jq: Cannot index array with string "status"` | Render responde 202 sin cuerpo cuando el deploy queda en cola | Si no hay id, se toma el último deploy del servicio | API y Cliente `live` |
| 12 | Newman fallaba 1 de 57 con "64 s" de respuesta | Marcas de tiempo del log que retroceden ~60 s | El reloj de Windows iba 63 s adelantado y Docker se resincronizaba a saltos | Sincronizar la hora de Windows | Newman 57/57, 380 ms promedio |
| 13 | SonarCloud tardaba 30+ min o fallaba ("bridge server") | Descarga de plugins de 200 s y tiempos negativos | Red lenta y el mismo salto de reloj | Volumen `sonar-cache` y reloj sincronizado | Quality Gate PASSED en 5–7 min |
| 14 | k6 no arrancaba en Jenkins | `Syntax error: "(" unexpected` | Los paréntesis de `p(95)` sin comillas en el shell | Comillas en `K6_PROMETHEUS_RW_TREND_STATS` | k6: 0 % errores, p95 390 ms |
| 15 | El Cliente en Render salía sin logo ni fondo | HTTP 404 en `/Images/logo.png` | 30 imágenes y videos nunca se versionaron | Se agregaron; GIF y videos de 77–82 MB se comprimieron con ffmpeg (20, 6 y 13 MB) | Imágenes servidas por Render |
| 16 | Docker se detuvo a mitad de dos pipelines | `500 Internal Server Error` del motor de Docker | Dos pipelines con contenedores pesados a la vez | Ejecutar los pipelines de uno en uno | Build #18 en verde |

## 9. Conclusiones técnicas y limitaciones

**Conclusiones:**
- El circuito completo funciona de punta a punta: un push dispara Jenkins, que prueba (63 + 32 JUnit y 20 Jest, 100 % JaCoCo), analiza (SonarCloud, Semgrep, Trivy), aplica la infraestructura con Terraform, despliega en Render, verifica con Newman (57/57) y mide con k6, mientras Prometheus, Grafana y Alertmanager vigilan la nube.
- Las compuertas sí detienen el despliegue: los builds con fallas (#12 a #15, #17) nunca desplegaron.
- La mayoría de las incidencias fueron de entorno (permisos, reloj, red, memoria), no de código, y cada una quedó registrada con su evidencia y su corrección.

**Limitaciones:**
- **Plan gratuito de Render:** 512 MB, 0.1 CPU, arranque en frío tras 15 min y base que expira a los 30 días.
- **Monitoreo local:** solo mide mientras Docker está encendido.
- **El proveedor de Terraform no actualiza servicios gratuitos** (incidencia 2).
- **Pendientes de seguridad:** H-03 y H-04.
- **Imágenes y videos del frontend pesados:** 409 MB, con GIF de hasta 77 MB y videos de 82 MB. Conviene comprimirlos o servirlos desde una CDN para mejorar la carga inicial.

## 10. Referencias

- Repositorios: https://github.com/Zayda1995fer/Ejercicio5 · https://github.com/Zayda1995fer/Ejercicio5Cliente
- Proveedor de Terraform de Render: https://registry.terraform.io/providers/render-oss/render/latest
- Plan gratuito de Render: https://render.com/docs/free
- Incidencia del proveedor (servicios gratis): https://github.com/render-oss/terraform-provider-render/issues/80
- Spring Boot Actuator y Micrometer Prometheus · Semgrep Registry (`p/java`, `p/owasp-top-ten`) · Trivy · k6 thresholds · Jenkins Configuration as Code

## Anexo A. Capturas a incluir

Identifica cada captura (Figura N + qué demuestra) y **tapa** tokens, correos y valores secretos.

1. Vista de etapas de los dos jobs en Jenkins (8085), en verde.
2. Resultados de JUnit y la cobertura JaCoCo en Jenkins.
3. Quality Gate de SonarCloud de los dos proyectos.
4. Fragmento de `semgrep.txt` y `trivy.txt`.
5. Salida de `terraform apply` y los recursos en el panel de Render.
6. Interfaz web desplegada: login y listado de proyectos.
7. Resultado de Newman en Jenkins.
8. Tablero de Grafana con datos reales.
9. Alertas en Prometheus y en Alertmanager. Para la demo, provocar `ServicioCaido` suspendiendo un servicio.
10. Reporte HTML de k6 y paneles de latencia y throughput durante la prueba.
