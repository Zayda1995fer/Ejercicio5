# Speech de presentación · Proyecto integrador DevOps

**Zayda Fernanda Vargas Vargas** · GIDS6102-E · Prof. Enrique Ramírez Ortíz
Duración aproximada: 12–15 minutos. Cada parte indica **qué abrir**, **qué decir** y **qué señalar en pantalla**.

---

## 0. Introducción (30 s)

**Qué decir:**
> "Buenas tardes, profesor. Mi proyecto es el **Administrador de proyectos Ejercicio5**, una aplicación web para registrar proyectos, tareas y comentarios.
> Sobre esta aplicación construí un **circuito DevOps completo**: cada vez que subo un cambio a GitHub, Jenkins lo compila, lo prueba, revisa su calidad y su seguridad, crea la infraestructura con código, lo despliega en la nube de Render, lo verifica con pruebas automáticas, mide su rendimiento y lo monitorea con Prometheus y Grafana.
> Todo lo que le voy a mostrar son ejecuciones reales."

---

## 1. Arquitectura (1 min)

**Qué abrir:** el diagrama `docs/arquitectura-devops.png`.

**Qué decir:**
> "Esta es la arquitectura. Tengo **dos repositorios en GitHub**: el del **backend**, que es la API REST en Spring Boot y también guarda toda la infraestructura, y el del **frontend**, que es la interfaz web.
> En el centro está **Jenkins**, que corre en Docker en mi computadora, en el puerto 8085. Jenkins se conecta con **SonarCloud** para la calidad y con **Render**, que es la nube donde vive la aplicación: ahí están la API, el cliente web y una base de datos **PostgreSQL 17** con conexión cifrada.
> Abajo está el **monitoreo**: Prometheus recolecta métricas de la nube cada 30 segundos, Grafana las muestra en un tablero y Alertmanager recibe las alertas."

**Señalar:** las flechas push → Jenkins → Render → Prometheus.

---

## 2. Control de versiones · GitHub (1 min)

**Qué abrir:** github.com/Zayda1995fer/Ejercicio5

**Qué decir:**
> "En el repositorio del backend tengo:
> - `src/`: el código de la API en Java 21 con Spring Boot.
> - `infra/terraform/`: la infraestructura de la nube escrita como código.
> - `infra/ansible/`: la configuración del entorno DevOps.
> - `Jenkinsfile.devops`: el pipeline, o sea, los pasos automáticos.
> - `postman/`: las pruebas de la API, y `rendimiento/`: la prueba de carga.
> - `docs/`: el informe, las capturas y el diagrama.
>
> Las contraseñas **no** están en GitHub: viven en un archivo `secrets.yml` que está ignorado por git y en las credenciales de Jenkins."

---

## 3. Infraestructura como código · Terraform (1.5 min)

**Qué abrir:** `infra/terraform/main.tf`

**Qué decir:**
> "Para la nube usé **Terraform**. Aquí declaro cuatro recursos:
> 1. `render_project`: el proyecto 'Ejercicio5 - Administrador de proyectos' en Render.
> 2. `render_postgres`: la base de datos PostgreSQL 17.
> 3. `render_web_service api`: el backend, que recibe la conexión a la base por variables de entorno.
> 4. `render_web_service cliente`: el frontend, que recibe la URL de la API.
>
> Terraform es **declarativo**: yo describo qué quiero y él calcula cómo llegar. Jenkins ejecutó `terraform apply` y respondió **'4 added'**. Ahora, cuando corro `terraform plan`, responde **'No changes'**: eso demuestra que la nube coincide exactamente con el código. No creé nada a mano en Render."

**Señalar en Jenkins:** artefacto `terraform-plan.txt` → "No changes".

---

## 4. Infraestructura como código · Ansible (1 min)

**Qué abrir:** `infra/ansible/site.yml` y `templates/jenkins.yaml.j2`

**Qué decir:**
> "Terraform crea la nube, pero el entorno DevOps de mi computadora lo configuro con **Ansible**. Con un solo comando, `ejecutar.ps1`, Ansible levanta en Docker:
> - Jenkins, con su usuario, credenciales y los dos jobs ya creados (con *Configuration as Code*).
> - Prometheus con sus reglas de alerta.
> - Alertmanager, Blackbox exporter y Grafana con su tablero.
>
> Ansible es **idempotente**: si lo vuelvo a correr, el resultado es el mismo. Por eso uso las dos herramientas: **Terraform aprovisiona la nube y Ansible configura el software**."

---

## 5. CI/CD · Jenkins (2.5 min)

**Qué abrir:** http://localhost:8085 → `ejercicio5-devops`

**Qué decir:**
> "Este es Jenkins. Tengo dos jobs: `ejercicio5-devops` para el backend y `ejercicio5cliente-ci` para el frontend. Jenkins revisa GitHub cada 5 minutos y, si hay un cambio, arranca el pipeline.
> En el **Stage View** se ve cada etapa como una columna:"

**Recorrer las columnas:**
> - "**Compilar, probar y cobertura:** Maven ejecuta 63 pruebas JUnit en el backend; en el frontend son 32 de JUnit y 20 de Jest para el JavaScript. **JaCoCo** mide la cobertura y exige el **100 %** de líneas y ramas."
> - "**Calidad:** SonarCloud."
> - "**Seguridad:** Semgrep y Trivy."
> - "**Terraform:** plan o apply."
> - "**Desplegar en Render:** Jenkins usa la API de Render para publicar exactamente el commit que pasó las pruebas, y espera a que quede *live*."
> - "**Newman:** prueba la API ya desplegada en la nube."
> - "**k6:** prueba de carga, que se activa con un parámetro."
> - "**Registros:** descarga los logs de Render."

**Señalar:** la gráfica de cobertura al 100 % y la de pruebas.

> "Lo importante son las **compuertas**: si una prueba o un análisis falla, las etapas siguientes no corren y **no se despliega**. Los builds rojos que se ven son precisamente eso: las compuertas funcionando. Cada falla está documentada en la bitácora del informe."

**Abrir dentro del build #18:**
- *Resultado de los tests* → "Aquí están las pruebas JUnit y las de Newman."
- *Cobertura JaCoCo* → "Todo al 100 %."
- *Artefactos* → "Aquí quedan guardados los reportes de cada herramienta."

---

## 6. Pruebas y cobertura (30 s)

**Qué decir:**
> "Las pruebas JUnit validan cada controlador, el modelo y las consultas a la base. JaCoCo comprueba que esas pruebas ejecuten el 100 % del código. Solo excluí la clase `Application`, que únicamente arranca Spring. Si la cobertura baja del 100 %, Maven falla y el pipeline se detiene."

---

## 7. Calidad · SonarCloud (1 min)

**Qué abrir:** sonarcloud.io → `Ejercicio5` y `Ejercicio5Cliente`

**Qué decir:**
> "SonarCloud analiza bugs, vulnerabilidades, *code smells* y código duplicado. El **Quality Gate está aprobado en los dos proyectos**; esa es la regla de aprobado para el código nuevo, y en Jenkins es bloqueante.
> Un ejemplo real: SonarCloud me detectó un **XSS** en el frontend, porque usaba `innerHTML` con datos del usuario. Lo corregí con `textContent` y agregué verificación de integridad (SRI) a las hojas de estilo externas. Los demás hallazgos los clasifiqué en el informe como corregidos, falsos positivos o riesgos aceptados, con su justificación."

---

## 8. Seguridad · Semgrep y Trivy (45 s)

**Qué abrir:** artefactos `semgrep.txt` y `trivy.txt`

**Qué decir:**
> "**Semgrep** es análisis estático de seguridad (SAST): revisa **mi código** con reglas de OWASP Top 10, Java, JavaScript, Dockerfile y Terraform. Encontró un hallazgo: tengo expuesto el endpoint de métricas de Actuator. Es un **riesgo aceptado**, porque Prometheus lo necesita y no expone datos sensibles.
> **Trivy** revisa las **librerías** que uso y busca contraseñas olvidadas en el código: **0 vulnerabilidades** en dependencias. Si apareciera una crítica con corrección disponible, el pipeline se detendría."

---

## 9. Despliegue en la nube · Render (1.5 min)

**Qué abrir:** panel de Render → proyecto "Ejercicio5 - Administrador de proyectos"

**Qué decir:**
> "En Render están los tres recursos que creó Terraform: la base PostgreSQL y los dos servicios, todos en estado *live*. Usé Render porque es gratis, sin tarjeta, y ofrece HTTPS y una base administrada con TLS."

**Abrir la app:** https://admin-proyectos-zayda-cliente.onrender.com
> "Esta es la aplicación desplegada. Voy a crear una cuenta, iniciar sesión y crear un proyecto con una tarea. Con eso pruebo todo el camino: **frontend → API → base de datos**."

**Abrir:** https://admin-proyectos-zayda-api.onrender.com/actuator/health
> "Y la API responde `UP`."

---

## 10. Pruebas de API en la nube · Postman/Newman (45 s)

**Qué abrir:** Jenkins → build → *Resultado de los tests* (Newman)

**Qué decir:**
> "La colección de Postman tiene 21 peticiones con **57 aserciones**. Prueba la salud del servicio, el registro e inicio de sesión de un usuario, y el alta, consulta, actualización y borrado de proyectos, tareas y comentarios. Newman la ejecuta desde Jenkins **contra la API ya desplegada**: **57 de 57**, con unos 380 ms de promedio. Al final limpia los datos de prueba."

---

## 11. Monitoreo y observabilidad (2 min)

**Prometheus** → http://localhost:9090/targets
> "Prometheus consulta cada 30 segundos las métricas que publica Spring Boot en `/actuator/prometheus`: peticiones, tiempos de respuesta, memoria, CPU y conexiones a la base. Además, el **Blackbox exporter** visita la app desde fuera, como lo haría un usuario. Aquí se ven los 6 destinos en verde."

**Prometheus → Alerts**
> "Tengo 6 reglas de alerta: servicio caído, tasa alta de errores 5xx, latencia p95 alta, memoria alta, CPU alta y pipeline fallido. Ahora están inactivas porque todo funciona."

**Grafana** → Dashboards → DevOps → *admin-proyectos · Monitoreo y observabilidad*
> "Grafana convierte esas métricas en un tablero de 13 paneles: disponibilidad, uptime, peticiones por segundo, errores, latencia p50/p95/p99, CPU, memoria, conexiones a la base, hilos y builds de Jenkins. Sirve para detectar problemas antes de que los reporte un usuario. Aquí se ve, por ejemplo, el pico de tráfico de la prueba de carga."

**Alertmanager** → http://localhost:9093
> "Alertmanager recibe las alertas activas. Está vacío porque no hay fallas. Durante el proyecto, la alerta **PipelineFallido** sí se activó con los builds fallidos y llegó aquí."

**(Opcional, demo de alerta):**
> "Si suspendo el cliente en Render, en unos dos minutos `ServicioCaido` pasa a *firing* y aparece en Alertmanager; al reanudarlo, se resuelve sola."

**Registros:**
> "Los logs de Render se descargan en cada build, en `render-logs.txt`, y también se pueden ver en el panel de Render."

**Trazas:**
> "No implementé trazas distribuidas porque son solo dos servicios síncronos, sin colas; con métricas por endpoint y logs es suficiente."

---

## 12. Rendimiento · k6 (1.5 min)

**Qué abrir:** Jenkins → build con *Rendimiento k6*, o Grafana durante la prueba

**Qué decir:**
> "Para el rendimiento usé **k6**. La prueba está escrita en JavaScript en el repositorio, así que siempre se repite igual. Cada usuario virtual lista proyectos, consulta un proyecto con sus tareas, revisa la salud del servicio y espera de 1 a 2 segundos.
> Definí **umbrales**: menos de 2 % de errores, p95 menor a 1.5 s, p99 menor a 3 s y checks mayores a 98 %. Si no se cumplen, la prueba falla sola y detiene el pipeline.
> Con **10 usuarios durante 2 minutos** contra Render obtuve: **1 483 peticiones, 8.6 peticiones por segundo, p95 de 390 ms y 0 % de errores**. Se cumplieron todos los umbrales."

**Análisis:**
> "En local el p95 era de 35 ms y en la nube de 390 ms. La diferencia es la red y que el plan gratuito tiene solo **0.1 de CPU**: ese es el **cuello de botella**, no la base de datos, porque el pool de conexiones nunca tuvo peticiones esperando. Para más usuarios habría que subir de plan."

---

## 13. Fallos y soluciones (1 min)

**Qué decir:**
> "Documenté 16 incidencias con su ciclo completo. Le cuento tres:
> 1. **Terraform no podía crear nada en Render.** El error decía que a la API key le faltaban permisos; era de solo lectura. Le di permisos de escritura y el apply creó los 4 recursos.
> 2. **Newman y SonarCloud fallaban al azar**, con tiempos de 64 segundos y tiempos negativos en los logs. La causa era que el reloj de Windows iba 63 segundos adelantado y Docker se resincronizaba a saltos. Sincronicé la hora y Newman pasó 57 de 57.
> 3. **El login funcionaba en local pero en la nube daba error 502.** El frontend reenviaba las cabeceras de la API, como `Transfer-Encoding: chunked`, y chocaban con las suyas. Lo corregí reenviando solo el estado y el cuerpo, y el login quedó funcionando."

---

## 14. Cierre (30 s)

**Qué decir:**
> "En resumen: el circuito funciona de punta a punta. Un push pasa por pruebas al 100 %, calidad, seguridad, infraestructura como código, despliegue en la nube, verificación con Newman, prueba de rendimiento con k6 y monitoreo continuo con alertas.
> Como mejoras, cifraría las contraseñas con BCrypt y agregaría Spring Security, guardaría el estado de Terraform en un backend remoto y enviaría las alertas por correo.
> Muchas gracias, quedo atenta a sus preguntas."

---

## Tarjeta rápida de números

| Qué | Número |
|---|---|
| Pruebas backend / frontend / Jest | 63 / 32 / 20 |
| Cobertura JaCoCo | 100 % |
| Newman en la nube | 57/57 aserciones, ~380 ms |
| k6 (10 VUs, 2 min) | 1 483 peticiones · 8.6 req/s · p95 390 ms · 0 % errores |
| Terraform | 4 recursos creados · luego "No changes" |
| Reglas de alerta | 6 |
| Paneles de Grafana | 13 |
| Incidencias documentadas | 16 |
