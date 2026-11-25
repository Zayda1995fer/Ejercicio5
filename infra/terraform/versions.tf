# PROYECTO INTEGRADOR · IaC de aprovisionamiento en la nube (Render)
terraform {
  required_version = ">= 1.6.0"

  required_providers {
    render = {
      source  = "render-oss/render"
      version = "~> 1.9"
    }
  }

  # Estado local. Jenkins lo guarda fuera del workspace con:
  #   terraform init -backend-config="path=/var/jenkins_home/tfstate/ejercicio5.tfstate"
  # El estado contiene la contrasena de la base: NUNCA se versiona (.gitignore).
  backend "local" {}
}

# Credenciales por variables de entorno (no se escriben en archivos):
#   RENDER_API_KEY  -> API key de tu cuenta de Render
#   RENDER_OWNER_ID -> ID de tu cuenta (empieza con usr- o tea-)
provider "render" {
  wait_for_deploy_completion = false
}
