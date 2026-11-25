# Ejecuta el playbook de Ansible dentro de un contenedor (no hace falta instalar Ansible en Windows).
# Uso (desde la raiz del repositorio, con Docker Desktop encendido):
#   powershell -ExecutionPolicy Bypass -File infra\ansible\ejecutar.ps1
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path "$PSScriptRoot\..\..").Path
if (-not (Test-Path "$PSScriptRoot\secrets.yml")) {
    Copy-Item "$PSScriptRoot\secrets.yml.example" "$PSScriptRoot\secrets.yml"
    Write-Host "Se creo infra\ansible\secrets.yml. Llenalo con tus valores y vuelve a ejecutar." -ForegroundColor Yellow
    exit 1
}
docker build -t ejercicio5/ansible:local "$PSScriptRoot"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
docker run --rm `
    -v "${repo}:/repo" `
    -v //var/run/docker.sock:/var/run/docker.sock `
    -e HOST_REPO_DIR="$($repo -replace '\','/')" `
    -e ANSIBLE_CONFIG=/repo/infra/ansible/ansible.cfg `
    ejercicio5/ansible:local ansible-playbook site.yml @args
exit $LASTEXITCODE
