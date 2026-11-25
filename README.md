# Ejercicio5 · Administrador de proyectos (backend + infraestructura)

API REST de un administrador de proyectos (usuarios, proyectos, tareas, asignaciones y comentarios)
en **Java 21 y Spring Boot 4**. Este repositorio también contiene la **infraestructura del sistema
completo** del proyecto integrador DevOps: Terraform, Ansible, monitoreo, Postman y k6.

| Repositorio | Contenido |
|---|---|
| **Ejercicio5** (este) | API REST, script de base de datos, infraestructura como código, pipeline de CI/CD, monitoreo, pruebas de API y de rendimiento, documentación |
| [Ejercicio5Cliente](https://github.com/Zayda1995fer/Ejercicio5Cliente) | Interfaz web (Thymeleaf/JS) que consume esta API, con su pipeline de CI |

**Proyecto integrador** · Gestión del Proceso de Desarrollo de Software · Unidad III: Proceso de liberación y monitoreo.

## Arquitectura DevOps

![Arquitectura DevOps](docs/arquitectura-devops.svg)

```mermaid
flowchart LR
    gh1[(GitHub<br/>Ejercicio5)] -->|poll| jb[Job ejercicio5-devops]
    gh2[(GitHub<br/>Ejercicio5Cliente)] -->|poll| jf[Job ejercicio5cliente-ci]
    jf -->|si pasa CI| jb
    jb & jf -->|análisis| sc[(SonarCloud)]
    jb -->|Terraform| render
    jb -->|despliegue por API| render
    subgraph render[Render · nube]
        cli[Cliente web] -->|HTTPS| api[API REST] -->|JDBC TLS| pg[(PostgreSQL 17)]
    end
    jb -->|Newman / k6| api
    prom[Prometheus] -->|/actuator/prometheus| render
    prom --> am[Alertmanager]
    gf[Grafana] --> prom
```

**Flujo:**
1. Cada push a `main` dispara su job en Jenkins.
2. El job del frontend compila, prueba (JUnit, Jest y JaCoCo) y analiza (SonarCloud, Semgrep y Trivy). Si todo pasa, dispara el job del backend en modo despliegue.
3. El job del backend hace lo mismo con la API.
4. Después ejecuta Terraform, despliega en Render el commit validado, prueba la API desplegada con Newman y mide el rendimiento con k6.
5. Prometheus, Grafana y Alertmanager cierran el ciclo con la retroalimentación: disponibilidad, errores, latencia, CPU, memoria y alertas.

## Herramientas y justificación

| Capacidad | Herramienta | Por qué |
|---|---|---|
| Versionado y CI/CD | Git, GitHub, **Jenkins** | Pipelines declarativos versionados (`Jenkinsfile.devops`). Jenkins se configura como código (JCasC). |
| Pruebas y cobertura | **Surefire + JaCoCo**, Jest | JaCoCo exige 100 % de líneas y ramas en la API y el Cliente. |
| Calidad | **SonarCloud** | Gratis para repositorios públicos, con Quality Gate bloqueante. |
| Seguridad (SAST) | **Semgrep** | Reglas OWASP Top 10, Java, JavaScript, secretos, Dockerfile y Terraform. |
| Seguridad (SCA) | **Trivy** | Vulnerabilidades de dependencias, secretos y configuración. Falla con CRÍTICAS corregibles. |
| IaC: aprovisionamiento | **Terraform** (`render-oss/render`) | Crea la base y los dos servicios en Render de forma declarativa y reproducible. |
| IaC: configuración | **Ansible** | Configura el entorno DevOps (Jenkins, Prometheus, Grafana, Alertmanager) de forma idempotente. |
| Nube | **Render** | Gratuito sin tarjeta: servicios Docker y PostgreSQL administrado con TLS. |
| Pruebas de API | **Postman + Newman** | 21 peticiones y 57 aserciones versionadas que corren contra la nube. |
| Monitoreo | **Prometheus, Grafana, Alertmanager, Blackbox** | Métricas de Actuator, disponibilidad externa, tablero y 6 reglas de alerta. |
| Rendimiento | **k6** | Carga controlada con umbrales de p95, p99, tasa de error y throughput. |

**Por qué la infraestructura vive en el backend:**
- El backend es el componente central: la base de datos y la API dependen de él.
- Así no se crea un tercer repositorio y el frontend conserva su repositorio independiente.
- El job del frontend dispara el despliegue en el job del backend, de modo que todo el sistema se despliega desde un solo lugar con un solo estado de Terraform.

## Estructura

```
src/                          API REST (controladores, modelos, repositorios) y pruebas
database/                     Script de la base (dbgestor.sql) y validaciones
Dockerfile                    Imagen de la API para Render
Jenkinsfile                   Pipeline de la Práctica 3 (Jenkins de Windows, puerto 8080)
Jenkinsfile.devops            Pipeline del proyecto integrador (Jenkins de Docker, puerto 8085)
sonar-project.properties      Configuración de SonarCloud
infra/terraform/              Aprovisionamiento en Render (PostgreSQL, API y Cliente)
infra/ansible/                Configuración del entorno DevOps local
infra/jenkins/                Imagen de Jenkins (Maven, Terraform, Docker CLI, plugins)
infra/monitoring/             Alertas, Alertmanager, Blackbox y tablero de Grafana
postman/                      Colección y ambientes (local y Render)
rendimiento/                  Escenario de carga de k6
docs/                         Guía, informe técnico, guion de defensa y diagrama
```

## Documentación

- [Guía de configuración paso a paso](docs/GUIA-CONFIGURACION.md)
- [Informe técnico](docs/INFORME-TECNICO.md)
- [Guion de la demostración y defensa](docs/DEFENSA.md)

## Ejecutar en local

```bash
# Credenciales por variables de entorno (nunca en el código)
set DB_URL=jdbc:mariadb://localhost:3306/dbgestor
set DB_USER=root
set DB_PASSWORD=<tu contraseña>
mvnw spring-boot:run
```

- Salud: http://localhost:8081/actuator/health
- Métricas: http://localhost:8081/actuator/prometheus
- Pruebas: `mvnw verify` (JUnit + JaCoCo con 100 % de líneas y ramas)

## Seguridad de la configuración

- Ninguna contraseña, token o llave se versiona. La configuración usa variables de entorno
  (`DB_URL`, `DB_USER`, `DB_PASSWORD`, `PORT`).
- `.gitignore` excluye `infra/ansible/secrets.yml`, los estados de Terraform y los archivos generados.
- Los secretos del pipeline viven en el almacén de credenciales de Jenkins (`sonar-token`,
  `render-api-key`, `render-owner-id`) y se enmascaran en los logs.
- La base en la nube solo acepta TLS. La imagen corre con un usuario sin privilegios.
- Los datos de usuarios del script SQL y de las pruebas son ficticios (`@ejemplo.test`).
