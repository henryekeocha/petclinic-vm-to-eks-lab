# syntax=docker/dockerfile:1
# ------------------------------------------------------------------
# ONE Dockerfile for every PetClinic service.
#   docker build -f docker/Dockerfile --build-arg SERVICE=customers-service --build-arg PORT=8081 .
#   config-server adds:  --target config-server
# Build context = repo root. Jars come from app/artifacts/<service>.jar
# (scripts/build-and-push.sh --jars puts them there).
# ------------------------------------------------------------------

# Stage 1: unpack the jar into layers. Libraries change rarely, our code often.
FROM eclipse-temurin:17-jre AS extract
WORKDIR /work
ARG SERVICE
COPY app/artifacts/${SERVICE}.jar app.jar
RUN java -Djarmode=tools -jar app.jar extract --layers --launcher --destination extracted

# Stage 2: the image we actually run.
FROM eclipse-temurin:17-jre AS app
WORKDIR /app

# A normal user, not root. If someone breaks in, they get less.
RUN useradd --system --uid 10001 --no-create-home petclinic

# Copy the layers from "rarely changes" to "changes every build",
# so a rebuild only re-sends the small top layer.
COPY --from=extract /work/extracted/dependencies/ ./
COPY --from=extract /work/extracted/spring-boot-loader/ ./
COPY --from=extract /work/extracted/snapshot-dependencies/ ./
COPY --from=extract /work/extracted/application/ ./

# "docker" profile = upstream's fixed hostnames (config-server, discovery-server...).
# In Kubernetes those are Service names, so the app needs NO code changes.
ENV SPRING_PROFILES_ACTIVE=docker
# Let Java size itself from the container's memory limit (70% for the heap).
ENV JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=70 -XX:+ExitOnOutOfMemoryError"

ARG PORT=8080
EXPOSE ${PORT}
USER 10001
ENTRYPOINT ["java", "org.springframework.boot.loader.launch.JarLauncher"]

# Stage 3 (config-server only): bake the pinned config files into the image.
FROM app AS config-server
COPY --chown=10001 legacy/config-repo/ /config/
ENV SPRING_PROFILES_ACTIVE=native GIT_REPO=/config
