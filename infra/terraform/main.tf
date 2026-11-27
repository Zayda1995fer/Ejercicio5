# ─────────────────────────────────────────────────────────────────────────────
# Proyecto de Render del ejercicio (agrupa la base y los dos servicios)
# Separado de otros proyectos de la cuenta; su entorno se llama "produccion".
# ─────────────────────────────────────────────────────────────────────────────
resource "render_project" "ejercicio5" {
  name = var.nombre_proyecto
  environments = {
    "produccion" : {
      name : "produccion",
      protected_status : "unprotected"
    }
  }
}

locals {
  entorno_id = render_project.ejercicio5.environments["produccion"].id
}

# ─────────────────────────────────────────────────────────────────────────────
# Base de datos: PostgreSQL administrado (reemplaza a MariaDB en la nube)
# ─────────────────────────────────────────────────────────────────────────────
resource "render_postgres" "db" {
  name           = "${var.prefijo}-db"
  plan           = var.plan_db
  region         = var.region
  version        = "17"
  database_name  = "dbgestor"
  database_user  = "gestor"
  environment_id = local.entorno_id

  # Conexion externa cifrada (sslmode=require) desde los servicios web.
  ip_allow_list = [
    { cidr_block = "0.0.0.0/0", description = "Servicios web de Render (conexion TLS obligatoria)" }
  ]
}

locals {
  # postgresql://usuario:contrasena@host/basededatos  ->  partes para JDBC
  pg = regex("^postgres(?:ql)?://([^:]+):([^@]+)@([^/:]+)(?::[0-9]+)?/(.+)$", render_postgres.db.connection_info.external_connection_string)

  jdbc_url = "jdbc:postgresql://${local.pg[2]}:5432/${local.pg[3]}?sslmode=require"
}

# ─────────────────────────────────────────────────────────────────────────────
# Backend: API REST (repositorio Ejercicio5)
# ─────────────────────────────────────────────────────────────────────────────
resource "render_web_service" "api" {
  name              = "${var.prefijo}-api"
  environment_id    = local.entorno_id
  plan              = var.plan_web
  region            = var.region
  health_check_path = "/actuator/health"

  runtime_source = {
    docker = {
      repo_url        = var.api_repo_url
      branch          = var.branch
      context         = "."
      dockerfile_path = "./Dockerfile"
      # El despliegue lo dispara Jenkins solo si pasan pruebas, calidad y seguridad
      auto_deploy = false
    }
  }

  env_vars = {
    DB_URL       = { value = local.jdbc_url }
    DB_USER      = { value = local.pg[0] }
    DB_PASSWORD  = { value = local.pg[1] }
    DB_POOL_SIZE = { value = "3" }
  }

  # El proveedor v1.9.x no puede ACTUALIZAR servicios del plan gratis
  # (github.com/render-oss/terraform-provider-render/issues/80). Terraform crea el
  # servicio y Jenkins despliega cada version por la API de Render; para cambiar la
  # configuracion se recrea con: terraform apply -replace=render_web_service.api
  lifecycle {
    ignore_changes = all
  }
}

# ─────────────────────────────────────────────────────────────────────────────
# Frontend: interfaz web (repositorio Ejercicio5Cliente, consume la API)
# ─────────────────────────────────────────────────────────────────────────────
resource "render_web_service" "cliente" {
  name              = "${var.prefijo}-cliente"
  environment_id    = local.entorno_id
  plan              = var.plan_web
  region            = var.region
  health_check_path = "/actuator/health"

  runtime_source = {
    docker = {
      repo_url        = var.cliente_repo_url
      branch          = var.branch
      context         = "."
      dockerfile_path = "./Dockerfile"
      auto_deploy     = false
    }
  }

  env_vars = {
    GESTOR_API_URL = { value = render_web_service.api.url }
  }

  lifecycle {
    ignore_changes = all
  }
}
