output "api_url" {
  description = "URL publica del backend"
  value       = render_web_service.api.url
}

output "cliente_url" {
  description = "URL publica del frontend"
  value       = render_web_service.cliente.url
}

output "api_service_id" {
  description = "ID del servicio API (Jenkins lo usa para desplegar)"
  value       = render_web_service.api.id
}

output "cliente_service_id" {
  description = "ID del servicio Cliente (Jenkins lo usa para desplegar)"
  value       = render_web_service.cliente.id
}

output "postgres_id" {
  description = "ID de la base PostgreSQL"
  value       = render_postgres.db.id
}

output "proyecto_id" {
  description = "ID del proyecto de Render que agrupa los recursos"
  value       = render_project.ejercicio5.id
}
