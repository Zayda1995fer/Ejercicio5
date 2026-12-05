# Guía de estudio · Cómo funciona todo el proyecto

**Zayda Fernanda Vargas Vargas** · Proyecto integrador · Gestión del Proceso de Desarrollo de Software

Esta guía explica **qué es cada pieza, dónde corre, cómo se usa y por qué se eligió**, con preguntas y respuestas para estudiar.

---

## 1. La idea en una frase

> "Cada vez que hago un cambio y lo subo a GitHub, Jenkins lo prueba, lo analiza, lo despliega en la nube (Render) y luego lo vigilo con Prometheus y Grafana. Si algo falla, el cambio no se publica."

Eso es **DevOps**: unir el desarrollo (Dev) con la operación (Ops) en un ciclo automático y repetible.

---

## 2. Mapa: dónde corre cada cosa

| Pieza | Qué es | Dónde corre | Cómo lo abro |
|---|---|---|---|
| **Frontend** (`Ejercicio5Cliente`) | La página web: login, proyectos, tareas | Render (nube) | https://admin-proyectos-zayda-cliente.onrender.com |
| **Backend** (`Ejercicio5`) | La API REST que guarda los datos | Render (nube) | https://admin-proyectos-zayda-api.onrender.com/actuator/health |
| **Base de datos** | PostgreSQL 17 | Render (nube) | Panel de Render → Postgres |
| **Jenkins** | El que automatiza (CI/CD) | Docker en mi PC | http://localhost:8085 |
| **Prometheus** | Recolecta métricas cada 30 s | Docker en mi PC | http://localhost:9090/targets y /alerts |
| **Grafana** | Dibuja las métricas en gráficas | Docker en mi PC | http://localhost:3000 |
| **Alertmanager** | Recibe las alertas activas | Docker en mi PC | http://localhost:9093 |
| **Blackbox exporter** | "Visita" la app como un usuario para ver si responde | Docker en mi PC | (lo usa Prometheus) |
| **SonarCloud** | Revisa la calidad del código | Nube de Sonar | sonarcloud.io → mis 2 proyectos |
| **GitHub** | Guarda el código (2 repositorios) | Nube | github.com/Zayda1995fer |

**¿Cómo se levanta lo de mi PC?** Con Docker Desktop abierto, todo se crea con **un solo comando** (Ansible):
```
powershell -ExecutionPolicy Bypass -File infra\ansible\ejecutar.ps1
```
Para ver que todo está arriba: `docker ps` (deben salir jenkins, prometheus, grafana, alertmanager y blackbox).

**¿Cómo se levanta lo de la nube?** Con **Terraform**, desde Jenkins (job `ejercicio5-devops`, parámetro `IAC_ACCION = apply`). Terraform crea la base y los dos servicios en Render.

---

## 3. El recorrido completo de un cambio (pipeline)

1. **Push** a GitHub.
2. **Jenkins** lo detecta (revisa GitHub cada 5 min) y arranca el pipeline.
3. **Compilar y probar:** Maven corre las pruebas JUnit (63 en el backend, 32 en el frontend) y Jest (20 de JavaScript). **JaCoCo** mide la cobertura y exige el 100 %.
4. **Calidad:** SonarCloud analiza el código y aplica el *Quality Gate*.
5. **Seguridad:** **Semgrep** (busca código peligroso: SAST) y **Trivy** (busca librerías con vulnerabilidades y secretos).
6. **Terraform:** `plan` o `apply` sobre Render.
7. **Despliegue:** Jenkins le pide a Render, por su API, que publique ese commit.
8. **Pruebas en la nube:** **Newman** (Postman por consola) prueba la API ya desplegada: 57 aserciones.
9. **Rendimiento:** **k6** simula usuarios (solo si `PRUEBA_CARGA = true`).
10. **Registros:** se descargan los logs de Render.
11. **Monitoreo continuo:** Prometheus, Grafana y Alertmanager vigilan todo el tiempo.

**Clave:** si un paso falla, los siguientes **no se ejecutan** y el cambio **no se publica**. A eso se le llama *compuerta de calidad*.

---

## 4. Cada herramienta: qué hace y por qué es buena

### Jenkins (CI/CD)
- **Qué hace:** ejecuta el pipeline escrito en `Jenkinsfile.devops`.
- **Por qué es bueno:** el pipeline es **código** (está en el repositorio y tiene historial). Jenkins es gratis, muy usado en la industria y tiene plugins para todo (JaCoCo, reportes HTML, credenciales).
- **Configuración como código:** usuario, credenciales y jobs vienen de `jenkins.yaml.j2` (JCasC). No se hizo nada a mano.

### Terraform (IaC: aprovisionar)
- **Qué hace:** crea la infraestructura en la nube a partir de archivos `.tf`.
- **Por qué es bueno:** es **declarativo**: describo *qué* quiero y Terraform calcula *cómo* llegar. Si lo corro otra vez y nada cambió, responde **"No changes"**. Así se demuestra que la nube coincide con el código.
- **Comandos:** `terraform plan` (muestra qué haría) y `terraform apply` (lo hace).

### Ansible (IaC: configurar)
- **Qué hace:** instala y configura el entorno DevOps: Jenkins, Prometheus, Grafana, Alertmanager y Blackbox.
- **Por qué es bueno:** es **idempotente**: correrlo 2 veces da el mismo resultado.
- **Diferencia con Terraform:** Terraform **crea** recursos en la nube; Ansible **configura** software.

### JUnit + JaCoCo
- JUnit prueba que cada método haga lo correcto. JaCoCo mide qué porcentaje del código ejecutaron las pruebas. Exijo **100 %** de líneas y ramas.

### SonarCloud (calidad)
- **Qué hace:** busca bugs, vulnerabilidades, *code smells* y duplicación.
- **Quality Gate:** una regla de aprobado/reprobado para el **código nuevo**. Pasó en los dos proyectos.
- **Ejemplo real:** encontró un **XSS** en el frontend (`innerHTML` con datos del usuario) y lo corregí con `textContent`.

### Semgrep (SAST) y Trivy (SCA)
- **Semgrep** lee *mi* código buscando patrones peligrosos (OWASP Top 10).
- **Trivy** revisa las *librerías de terceros* y busca contraseñas olvidadas. Resultado: **0 vulnerabilidades** en dependencias.

### Postman / Newman
- Postman sirve para crear las pruebas de la API (la colección). **Newman** las ejecuta desde la consola dentro de Jenkins.
- Resultado: **57/57 aserciones** contra la API en Render (crea usuario, proyecto, tarea y comentario, los consulta y los borra).

### k6 (rendimiento)
- **Qué hace:** simula muchos usuarios usando la API al mismo tiempo y mide qué tan rápido responde.
- **Por qué es bueno:**
  1. La prueba es **código** (JavaScript): `rendimiento/k6-admin-proyectos.js`. Se versiona y se repite igual siempre.
  2. Tiene **umbrales (*thresholds*)**: si el p95 pasa de 1.5 s o los errores pasan de 2 %, la prueba **falla sola**. Por eso sirve como compuerta en Jenkins.
  3. Es ligero: con un solo comando simula decenas de usuarios.
  4. **Manda sus métricas a Prometheus**, así que en Grafana veo la carga **en vivo**.
- **Mis resultados en Render (10 usuarios, 2 min):** 1 483 peticiones, 8.6 req/s, **p95 = 390 ms**, **0 % errores**, checks 100 %.

### Prometheus (métricas)
- **Qué hace:** cada 30 s "pregunta" (*scrape*) a cada servicio por sus métricas y las guarda como series de tiempo.
- **De dónde salen las métricas:** Spring Boot Actuator + Micrometer publican `/actuator/prometheus` (peticiones, tiempos, memoria, CPU, conexiones a la base). Blackbox mide desde fuera si la app responde.
- **Alertas:** tiene 6 reglas (`ServicioCaido`, `TasaErrores5xxAlta`, `LatenciaP95Alta`, `MemoriaHeapAlta`, `CPUAlta`, `PipelineFallido`).

### Grafana (visualización)
- **Qué hace:** convierte las métricas de Prometheus en un **tablero** con gráficas.
- **Por qué es bueno:** en una sola pantalla veo si la app está **arriba**, cuántas peticiones recibe, cuántos errores hay, qué tan lenta está (p50/p95/p99), CPU, memoria, conexiones a la base y builds de Jenkins. Sirve para **detectar problemas antes de que el usuario los reporte**.
- **Mi tablero:** Dashboards → DevOps → *admin-proyectos · Monitoreo y observabilidad* (13 paneles).

### Alertmanager
- Recibe las alertas que Prometheus dispara y las agrupa. **Si está vacío es porque no hay fallas** (eso es bueno).

---

## 5. Conceptos que te pueden preguntar

| Concepto | Explicación sencilla |
|---|---|
| **CI** (Integración continua) | Cada cambio se compila y prueba automáticamente |
| **CD** (Entrega/Despliegue continuo) | Si pasa todo, se publica automáticamente |
| **IaC** | La infraestructura se define en archivos de código, no a mano |
| **Idempotente** | Ejecutarlo varias veces da el mismo resultado |
| **Quality Gate** | Regla de aprobado/reprobado de SonarCloud |
| **SAST** | Análisis estático de seguridad de *mi* código (Semgrep) |
| **SCA** | Análisis de las *librerías* que uso (Trivy) |
| **p95** | El 95 % de las peticiones tardó **menos** que este valor. Es mejor que el promedio porque muestra lo que sufren los usuarios más lentos |
| **p99** | Igual, pero para el 99 % |
| **Throughput** | Peticiones por segundo que atiende el sistema |
| **VU** (usuario virtual) | Un usuario simulado por k6 |
| **Threshold** | Límite que, si se rebasa, hace fallar la prueba |
| **Scrape** | Cuando Prometheus va a leer las métricas de un servicio |
| **Observabilidad** | Métricas + registros (logs) + trazas para entender qué pasa dentro del sistema |
| **Arranque en frío** | El plan gratis de Render "duerme" la app tras 15 min; la primera petición tarda cerca de 1 min |

---

## 6. Cómo generar cada reporte

| Reporte | Cómo se genera | Dónde se ve |
|---|---|---|
| **Pruebas JUnit** | Automático en cada build | Jenkins → build → *Resultado de los tests* |
| **Cobertura JaCoCo** | Automático (`mvn verify`) | Jenkins → build → *Cobertura JaCoCo* o *JaCoCo API* |
| **SonarCloud** | Automático (etapa *Calidad*) | sonarcloud.io → proyecto → *Summary* |
| **Semgrep / Trivy** | Automático (etapa *Seguridad*) | Jenkins → build → *Artefactos* → `reportes/semgrep.txt`, `trivy.txt` |
| **Terraform** | Jenkins con `IAC_ACCION = plan` o `apply` | Artefactos → `terraform-plan.txt` / `terraform-apply.txt` |
| **Newman** | Automático después del despliegue | Jenkins → *Resultado de los tests* y `newman.json` |
| **k6** | Jenkins → *Build with Parameters* → marcar **PRUEBA_CARGA** → *Build* | Jenkins → build → **Rendimiento k6** (reporte HTML) y Grafana durante la prueba |
| **Logs de Render** | Automático (última etapa) | Artefactos → `render-logs.txt` y panel de Render → *Logs* |

**Para correr k6 en vivo frente al profe:**
1. Jenkins → `ejercicio5-devops` → **Build with Parameters**.
2. `IAC_ACCION = ninguna`, `SOLO_DESPLIEGUE = true`, `DESPLEGAR = false`, **`PRUEBA_CARGA = true`**.
3. **Build**. Mientras corre (unos 3 min), abrir Grafana y ver subir el throughput y la latencia.
4. Al terminar: build → *Rendimiento k6*.

**Para provocar una alerta en vivo:**
1. Render → servicio del Cliente → *Settings* → **Suspend**.
2. En unos 2 min `ServicioCaido` pasa a **FIRING** en Prometheus → Alerts, y aparece en Alertmanager.
3. **Resume** en Render y la alerta se resuelve.

---

## 7. Preguntas probables y cómo responderlas

**¿Por qué k6 y no JMeter?**
"Porque la prueba es código JavaScript versionado en el repositorio, tiene umbrales que hacen fallar el pipeline automáticamente, es ligero y manda sus métricas a Prometheus para verlas en Grafana. JMeter es más pesado y se configura con interfaz gráfica."

**¿Para qué sirve Grafana si ya tengo Prometheus?**
"Prometheus guarda y consulta las métricas; Grafana las convierte en un tablero visual. Con Grafana veo de un vistazo la disponibilidad, la latencia y los errores, sin escribir consultas."

**¿Qué significa p95 = 390 ms?**
"Que el 95 % de las peticiones respondió en menos de 390 milisegundos. Uso el p95 porque el promedio esconde las peticiones lentas."

**¿Cuál es el cuello de botella?**
"La CPU del plan gratuito de Render (0.1 CPU). En local el p95 era de 35 ms; en la nube, 390 ms. La base no fue el problema: el pool de conexiones nunca tuvo peticiones esperando."

**¿Por qué Terraform y Ansible, si los dos son IaC?**
"Tienen alcances distintos. Terraform aprovisiona recursos en la nube (base y servicios en Render). Ansible configura el software del entorno DevOps (Jenkins, Prometheus, Grafana). El documento pide cubrir los dos."

**¿Cómo sé que la nube coincide con el código?**
"Corro `terraform plan` y responde *No changes*."

**¿Qué pasa si una prueba falla?**
"El pipeline se detiene y no se despliega. Los builds rojos de Jenkins son justo eso: las compuertas funcionando."

**¿Cómo cuidas las contraseñas?**
"Están en `secrets.yml`, que no se sube a GitHub, y en las credenciales de Jenkins, que se enmascaran en los logs. La app las lee de variables de entorno. Trivy y Semgrep buscan secretos en cada build."

**¿Por qué PostgreSQL en la nube si en local usas MariaDB?**
"Render no ofrece MySQL gratis. JPA abstrae el dialecto, así que el código no cambió; solo cambia la URL de conexión. Newman lo comprobó: 57/57."

**¿Por qué Alertmanager está vacío?**
"Porque no hay ninguna falla ahora. Las reglas están en Prometheus → Alerts. Puedo provocar una suspendiendo el servicio en Render."

**¿Qué problemas tuviste?**
"Tres ejemplos: la API key de Render era de solo lectura y Terraform no podía crear nada; el reloj de Windows iba 63 s adelantado y hacía fallar Newman y SonarCloud; y en la nube el login daba 502 porque el frontend reenviaba las cabeceras de la API (`Transfer-Encoding`). Lo corregí reenviando solo el estado y el cuerpo."

**¿Por qué no hay trazas distribuidas?**
"Son solo dos servicios síncronos, sin colas. Con métricas por endpoint y logs basta. El documento las pide *cuando sean aplicables*."

**¿Qué mejorarías?**
"Cifrar contraseñas con BCrypt y agregar Spring Security, guardar el estado de Terraform en un backend remoto y mandar las alertas por correo o Slack."
