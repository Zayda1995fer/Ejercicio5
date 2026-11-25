# PROYECTO INTEGRADOR: Jenkins con las herramientas del pipeline ya instaladas
FROM jenkins/jenkins:lts-jdk21

USER root
# Docker CLI (las herramientas de seguridad, Newman y k6 corren en contenedores)
COPY --from=docker:27.3.1-cli /usr/local/bin/docker /usr/local/bin/docker
# Maven 3.9 para compilar y probar los microservicios
COPY --from=maven:3.9.9-eclipse-temurin-21 /usr/share/maven /opt/maven
RUN ln -s /opt/maven/bin/mvn /usr/local/bin/mvn
# Terraform para el aprovisionamiento en Render
COPY --from=hashicorp/terraform:1.9.8 /bin/terraform /usr/local/bin/terraform
RUN apt-get update && apt-get install -y --no-install-recommends curl jq && rm -rf /var/lib/apt/lists/*
USER jenkins

# Plugins y configuracion como codigo (JCasC): sin pasos manuales en el asistente
COPY plugins.txt /usr/share/jenkins/ref/plugins.txt
RUN jenkins-plugin-cli --plugin-file /usr/share/jenkins/ref/plugins.txt
ENV JAVA_OPTS="-Djenkins.install.runSetupWizard=false"
ENV CASC_JENKINS_CONFIG=/var/jenkins_home/casc/jenkins.yaml
