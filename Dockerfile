# Stage 1 - Builder
FROM maven:3.9-eclipse-temurin-21 AS builder

WORKDIR /app

COPY pom.xml .

COPY src ./src

RUN --mount=type=cache,target=/root/.m2 \
	mvn -B clean package -DskipTests


# Stage 2 - Production
FROM eclipse-temurin:21-jre AS production

WORKDIR /app

RUN apt-get update \
	&& apt-get install -y --no-install-recommends curl \
	&& rm -rf /var/lib/apt/lists/*

RUN groupadd --system --gid 10001 appgroup \
	&& useradd --system --uid 10001 --gid appgroup \
	--no-create-home --shell /usr/sbin/nologin appuser

RUN mkdir -p /app/data \
    && chown -R appuser:appgroup /app/data

COPY --from=builder /app/target/*.jar app.jar

USER appuser

HEALTHCHECK --interval=30s --timeout=5s \
			--retries=3 --start-period=40s \
			CMD [ "curl", "-f", "http://127.0.0.1:8080/actuator/health" ]

EXPOSE 8080

ENTRYPOINT [ "java", "-jar" ]

CMD [ "app.jar" ]
