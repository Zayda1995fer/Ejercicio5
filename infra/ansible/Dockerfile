# Contenedor con Ansible para ejecutar el playbook desde Windows sin instalar nada
FROM python:3.12-slim
RUN pip install --no-cache-dir ansible-core==2.17.7 docker==7.1.0 \
 && ansible-galaxy collection install community.docker:4.1.0
WORKDIR /repo/infra/ansible
