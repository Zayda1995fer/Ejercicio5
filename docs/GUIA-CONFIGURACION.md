# Guía de configuración del circuito DevOps

Deja funcionando, desde cero, el circuito del proyecto integrador con dos repositorios:
- **Ejercicio5** (backend + infraestructura)
- **Ejercicio5Cliente** (frontend)

> **Regla de oro:** las contraseñas, tokens y API keys **solo** van en
> `infra/ansible/secrets.yml` (ignorado por git), que llena Jenkins.
> Nunca en el código, en el README ni en capturas.

## 0. Requisitos en tu PC

| Herramienta | Para qué |
|---|---|
| Docker Desktop **abierto** | Jenkins, Prometheus, Grafana, Ansible, Semgrep, Trivy, Newman y k6 corren en contenedores |
| Git | Subir los cambios de los dos repositorios |

No necesitas instalar Ansible, Terraform, Maven, Newman ni k6.

Tu Jenkins de Windows (puerto 8080, Práctica 3) **no se modifica**. El del proyecto integrador usa el **8085**.

## 1. SonarCloud (una vez)

1. https://sonarcloud.io → *Log in with GitHub*.
2. **"+" → Analyze new project**. Elige tu organización, marca **Ejercicio5** y **Ejercicio5Cliente** y da clic en **Set Up**.
   - Si no aparecen, entra a *GitHub app configuration* y dales acceso.
3. En cada proyecto: *Administration → Analysis Method* y **apaga "Automatic Analysis"** (lo hace Jenkins).
4. En cada proyecto, en **Information**, revisa la *Organization Key* y la *Project Key*.
   - Si son distintas a las de `sonar-project.properties` de cada repo, corrígelas ahí.
   - Los valores por defecto son `zayda1995fer`, `Zayda1995fer_Ejercicio5` y `Zayda1995fer_Ejercicio5Cliente`.
5. Clic en tu avatar → *My Account → Security → Generate Token*. Copia el token.

## 2. Render (una vez)

> **No crees proyectos, servicios ni bases a mano.** Terraform crea el proyecto
> **"Ejercicio5 - Administrador de proyectos"** (entorno `produccion`) con la base y los dos
> servicios adentro, separado de tus otros proyectos (por ejemplo "My project").
> Render permite solo **una** PostgreSQL gratis por cuenta.

1. *Account Settings → Git Providers*: autoriza a Render para **Ejercicio5** y **Ejercicio5Cliente**.
2. *Account Settings → API Keys → Create API Key*. Copia la key.
3. Copia tu **Owner ID**: aparece en *Account Settings* y empieza con `usr-`.

## 3. Subir los cambios (tú)

En cada repositorio (`Ejercicio\Ejercicio5` y `Ejercicio\Ejercicio5Cliente`):

```bash
git push origin main
```

## 4. Secretos y entorno DevOps con Ansible

Desde la carpeta del repositorio **Ejercicio5**, en PowerShell:

```bash
powershell -ExecutionPolicy Bypass -File infra\ansible\ejecutar.ps1
```

La primera vez crea `infra\ansible\secrets.yml` y se detiene. Llénalo:

| Variable | Valor |
|---|---|
| `jenkins_admin_password` | Contraseña nueva del usuario `admin` de Jenkins (8+ caracteres) |
| `grafana_admin_password` | Contraseña nueva del usuario `admin` de Grafana (8+ caracteres) |
| `sonar_token` | Token de SonarCloud |
| `render_api_key` | API key de Render |
| `render_owner_id` | Owner ID de Render (`usr-...`) |

Vuelve a ejecutar el mismo comando. Ansible hace lo siguiente:
- Construye la imagen de Jenkins.
- Crea por código el usuario, las credenciales y los dos jobs.
- Levanta el monitoreo.

| Servicio | URL | Usuario |
|---|---|---|
| Jenkins | http://localhost:8085 | `admin` |
| Grafana | http://localhost:3000 | `admin` |
| Prometheus | http://localhost:9090 | — |
| Alertmanager | http://localhost:9093 | — |

## 5. Primera ejecución: crear la nube con Terraform

En Jenkins abre el job **ejercicio5-devops → Build with Parameters** con:
- `IAC_ACCION = apply`
- `DESPLEGAR = true`
- `DESPLEGAR_CLIENTE = true`

Terraform crea en Render el proyecto del ejercicio con la PostgreSQL y los servicios de la API y del Cliente.

Al terminar, el log muestra las URL públicas (`terraform output`). Cópialas en:
- `infra/ansible/group_vars_all.yml` (`api_url`, `cliente_url`)
- `postman/render.postman_environment.json`

Después haz commit y push, y vuelve a ejecutar `ejecutar.ps1` para que Prometheus vigile esas URL.

> En Render los subdominios `*.onrender.com` son globales: usa **siempre** las URL que da
> Terraform. El prefijo de los recursos es `admin-proyectos-zayda`.
>
> El plan gratis duerme los servicios tras 15 min sin tráfico. Prometheus los consulta cada
> 30 s, así que mientras el monitoreo esté encendido permanecen despiertos. La base gratis
> expira 30 días después de crearse.

## 6. Ejecuciones normales

| Cambio | Qué pasa |
|---|---|
| Push al **backend** | `ejercicio5-devops`: CI de la API, `terraform plan`, despliegue de la API, Newman |
| Push al **frontend** | `ejercicio5cliente-ci`: CI del Cliente; si pasa, dispara `ejercicio5-devops` en modo solo despliegue con ese commit |
| Prueba de rendimiento | `ejercicio5-devops` con `PRUEBA_CARGA = true` (10 usuarios virtuales por defecto) |

Jenkins revisa los repositorios cada 5 min.

## 7. Qué mostrar en la revisión presencial

Ver [DEFENSA.md](DEFENSA.md).
