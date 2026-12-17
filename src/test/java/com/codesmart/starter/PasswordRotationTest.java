package com.codesmart.starter;

import static org.assertj.core.api.Assertions.assertThat;

import com.zaxxer.hikari.HikariDataSource;
import java.net.URI;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.assertj.MockMvcTester;
import org.testcontainers.containers.GenericContainer;
import org.testcontainers.containers.wait.strategy.Wait;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;
import org.testcontainers.postgresql.PostgreSQLContainer;
import software.amazon.awssdk.auth.credentials.AwsBasicCredentials;
import software.amazon.awssdk.auth.credentials.StaticCredentialsProvider;
import software.amazon.awssdk.regions.Region;
import software.amazon.awssdk.services.secretsmanager.SecretsManagerClient;

/** Runs with the configuration used on ECS. Moto stands in for Secrets Manager. */
@Testcontainers
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("aws")
class PasswordRotationTest {

    private static final String[] SDK_PROPERTIES = {
        "aws.endpointUrlSecretsManager", "aws.region", "aws.accessKeyId", "aws.secretAccessKey"};

    @Container
    static final PostgreSQLContainer POSTGRES = new PostgreSQLContainer("postgres:17-alpine")
            .withDatabaseName("starter").withUsername("starter").withPassword("before");

    @Container
    static final GenericContainer<?> MOTO = new GenericContainer<>("motoserver/moto:5.2.7")
            .withExposedPorts(5000).waitingFor(Wait.forHttp("/moto-api/"));

    private static SecretsManagerClient secrets;
    private static String secretArn;

    @Autowired
    MockMvcTester mvc;

    @Autowired
    HikariDataSource dataSource;

    @DynamicPropertySource
    static void ecsEnvironment(DynamicPropertyRegistry registry) {
        String endpoint = "http://%s:%d".formatted(MOTO.getHost(), MOTO.getMappedPort(5000));
        secrets = SecretsManagerClient.builder()
                .endpointOverride(URI.create(endpoint))
                .region(Region.EU_CENTRAL_1)
                .credentialsProvider(StaticCredentialsProvider.create(AwsBasicCredentials.create("test", "test")))
                .build();
        secretArn = secrets.createSecret(s -> s.name("starter-db").secretString(credentials("before"))).arn();

        // The driver builds its own client, which only the standard SDK settings can reach.
        String[] values = {endpoint, "eu-central-1", "test", "test"};
        for (int i = 0; i < SDK_PROPERTIES.length; i++) {
            System.setProperty(SDK_PROPERTIES[i], values[i]);
        }

        registry.add("spring.datasource.url", () -> "jdbc-secretsmanager:postgresql://%s:%d/starter"
                .formatted(POSTGRES.getHost(), POSTGRES.getMappedPort(5432)));
        registry.add("DB_SECRET_ARN", () -> secretArn);
    }

    @AfterAll
    static void restoreSdkSettings() {
        for (String property : SDK_PROPERTIES) {
            System.clearProperty(property);
        }
        secrets.close();
    }

    @Test
    void newConnectionsWorkAfterThePasswordWasRotated() throws SQLException {
        assertThat(mvc.get().uri("/api/notes")).hasStatusOk();

        try (Connection admin = DriverManager.getConnection(POSTGRES.getJdbcUrl(), "starter", "before")) {
            admin.createStatement().execute("ALTER ROLE starter PASSWORD 'after'");
        }
        secrets.putSecretValue(s -> s.secretId(secretArn).secretString(credentials("after")));
        dataSource.getHikariPoolMXBean().softEvictConnections();

        assertThat(mvc.get().uri("/api/notes")).hasStatusOk();
    }

    private static String credentials(String password) {
        return """
                {"username": "starter", "password": "%s"}""".formatted(password);
    }
}
