# Ejecuta el playbook de Ansible dentro de un contenedor (no hace falta instalar Ansible en Windows).
# Uso (desde la raiz del repositorio, con Docker Desktop encendido):
#   powershell -ExecutionPolicy Bypass -File infra\ansible\ejecutar.ps1
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path "$PSScriptRoot\..\..").Path
if (-not (Test-Path "$PSScriptRoot\secrets.yml")) {
    # Plantilla vacia: llenala TU MISMA. secrets.yml esta en .gitignore y nunca se sube.
    @'
jenkins_admin_password: ""   # contrasena nueva del usuario admin de Jenkins (8+ caracteres)
grafana_admin_password: ""   # contrasena nueva del usuario admin de Grafana (8+ caracteres)
sonar_token: ""              # SonarCloud > My Account > Security > Generate token
render_api_key: ""           # Render > Account Settings > API Keys
render_owner_id: ""          # Render > Account Settings (usr-...)
'@ | Set-Content -Encoding utf8 "$PSScriptRoot\secrets.yml"
    Write-Host "Se creo infra\ansible\secrets.yml. Llenalo con tus valores y vuelve a ejecutar." -ForegroundColor Yellow
    exit 1
}
docker build -t ejercicio5/ansible:local "$PSScriptRoot"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
docker run --rm `
    -v "${repo}:/repo" `
    -v //var/run/docker.sock:/var/run/docker.sock `
    -e HOST_REPO_DIR="$($repo -replace '\\','/')" `
    -e ANSIBLE_CONFIG=/repo/infra/ansible/ansible.cfg `
    ejercicio5/ansible:local ansible-playbook site.yml @args
exit $LASTEXITCODE
