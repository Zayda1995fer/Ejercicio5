# PROYECTO INTEGRADOR: imagen de Ejercicio5MyAPIGestor para Render (plan gratis: 512 MB RAM, 0.1 CPU)
# Etapa 1: compila el JAR con Maven 3.9 (las pruebas ya se ejecutaron en Jenkins)
FROM maven:3.9.9-eclipse-temurin-21-alpine AS build
WORKDIR /app
COPY pom.xml ./
RUN mvn -B -q dependency:go-offline
COPY src/ src/
RUN mvn -B -q package -DskipTests -Djacoco.skip=true && cp target/*.jar app.jar

# Etapa 2: solo el JRE y el JAR, ejecutado con un usuario sin privilegios
FROM eclipse-temurin:21-jre-alpine
RUN addgroup -S app && adduser -S app -G app
WORKDIR /app
COPY --from=build /app/app.jar app.jar
USER app
ENV JAVA_OPTS="-XX:MaxRAMPercentage=70 -XX:+UseSerialGC -Xss512k -XX:TieredStopAtLevel=1"
EXPOSE 8081
HEALTHCHECK --interval=30s --timeout=5s --start-period=90s CMD wget -qO- http://localhost:${PORT:-8081}/actuator/health || exit 1
ENTRYPOINT ["sh", "-c", "exec java $JAVA_OPTS -jar app.jar"]
