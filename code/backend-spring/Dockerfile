# Stage 1: build the jar with Maven
FROM maven:3.9-eclipse-temurin-25 AS build
WORKDIR /src
COPY pom.xml .
# Download the dependencies in a layer of their own – it is reused as long as pom.xml does not change
RUN mvn -q dependency:go-offline
COPY src src
RUN mvn -q package

# Stage 2: only the Java runtime and the jar
FROM eclipse-temurin:25-jre
WORKDIR /app
COPY --from=build /src/target/app.jar app.jar
EXPOSE 8000
CMD ["java", "-jar", "app.jar"]
