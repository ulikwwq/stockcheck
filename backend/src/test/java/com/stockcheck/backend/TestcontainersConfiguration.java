package com.stockcheck.backend;

import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.boot.testcontainers.service.connection.ServiceConnection;
import org.springframework.context.annotation.Bean;
import org.testcontainers.postgresql.PostgreSQLContainer;
import org.testcontainers.utility.DockerImageName;

/**
 * PostgreSQL for tests that need a real database.
 *
 * <p>One container is started per test JVM and shared by every Spring test
 * context that imports this configuration. {@code @ServiceConnection} points the
 * datasource at it, so DB_URL and a locally running PostgreSQL are not used.
 * Flyway applies the regular migrations from {@code db/migration} on startup.
 *
 * <p>The bean has no destroy method: closing one cached test context must not
 * stop the container for the others. Testcontainers removes it when the JVM exits.
 */
@TestConfiguration(proxyBeanMethods = false)
public class TestcontainersConfiguration {

    private static final PostgreSQLContainer POSTGRES =
            new PostgreSQLContainer(DockerImageName.parse("postgres:17"));

    static {
        POSTGRES.start();
    }

    @Bean(destroyMethod = "")
    @ServiceConnection
    PostgreSQLContainer postgresContainer() {
        return POSTGRES;
    }
}
