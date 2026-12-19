FROM eclipse-temurin:25-jdk

WORKDIR /app

COPY . .

RUN ./gradlew clean bootJar --no-daemon

EXPOSE 8080

# The deployed image runs with the prod profile: startup fails unless JWT_SECRET
# is set to a unique value of at least 32 bytes.
ENV SPRING_PROFILES_ACTIVE=prod

CMD ["java", "-jar", "build/libs/backend-0.0.1-SNAPSHOT.jar"]