variable "api_repo_url" {
  description = "Repositorio publico del backend (Render construye su Dockerfile)"
  type        = string
  default     = "https://github.com/Zayda1995fer/Ejercicio5"
}

variable "cliente_repo_url" {
  description = "Repositorio publico del frontend (Render construye su Dockerfile)"
  type        = string
  default     = "https://github.com/Zayda1995fer/Ejercicio5Cliente"
}

variable "branch" {
  description = "Rama que se despliega"
  type        = string
  default     = "main"
}

variable "region" {
  description = "Region de Render (ohio, oregon, virginia, frankfurt, singapore)"
  type        = string
  default     = "ohio"
}

variable "plan_web" {
  description = "Plan de los servicios web. free = 512 MB RAM, se duerme tras 15 min sin trafico"
  type        = string
  default     = "free"
}

variable "plan_db" {
  description = "Plan de PostgreSQL. free = 1 GB, expira 30 dias despues de crearse"
  type        = string
  default     = "free"
}

variable "prefijo" {
  description = "Prefijo de los nombres de los recursos (debe ser unico en tu cuenta)"
  type        = string
  default     = "admin-proyectos-zayda"
}

variable "nombre_proyecto" {
  description = "Nombre del proyecto en el panel de Render"
  type        = string
  default     = "Ejercicio5 - Administrador de proyectos"
}
