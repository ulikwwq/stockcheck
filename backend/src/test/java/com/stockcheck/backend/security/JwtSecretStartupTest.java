package com.stockcheck.backend.security;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.boot.test.context.runner.ApplicationContextRunner;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Import;

import java.util.Base64;

import static org.assertj.core.api.Assertions.assertThat;

class JwtSecretStartupTest {

    private static final String STRONG_SECRET =
            "9f8e7d6c5b4a39281706f5e4d3c2b1a0ffeeddccbbaa99887766554433221100";
    private static final String SHORT_SECRET = "00112233445566778899aabbccddeeff"; // 16 bytes as hex

    @Configuration
    @EnableConfigurationProperties(JwtProperties.class)
    @Import(JwtService.class)
    static class JwtConfig {
    }

    private final ApplicationContextRunner runner = new ApplicationContextRunner()
            .withUserConfiguration(JwtConfig.class);

    private ApplicationContextRunner prod() {
        return runner.withInitializer(ctx -> ctx.getEnvironment().setActiveProfiles(JwtProperties.PRODUCTION_PROFILE));
    }

    @Test
    @DisplayName("prod: startup fails when JWT_SECRET is not set (development default applies)")
    void prodFailsWithDefaultSecret() {
        prod().run(ctx -> {
            assertThat(ctx).hasFailed();
            assertThat(ctx.getStartupFailure()).rootCause()
                    .isInstanceOf(IllegalStateException.class)
                    .hasMessageContaining("development default")
                    .hasMessageNotContaining(JwtSecrets.DEVELOPMENT_DEFAULT);
        });
    }

    @Test
    @DisplayName("prod: startup fails when the default secret is passed explicitly")
    void prodFailsWithExplicitDefaultSecret() {
        prod().withPropertyValues("security.jwt.secret=" + JwtSecrets.DEVELOPMENT_DEFAULT.toLowerCase())
                .run(ctx -> assertThat(ctx).hasFailed());
    }

    @Test
    @DisplayName("prod: startup fails when the secret is blank")
    void prodFailsWithBlankSecret() {
        prod().withPropertyValues("security.jwt.secret=")
                .run(ctx -> {
                    assertThat(ctx).hasFailed();
                    assertThat(ctx.getStartupFailure()).rootCause().hasMessageContaining("not set");
                });
    }

    @Test
    @DisplayName("prod: startup fails when the secret is shorter than 32 bytes, without printing it")
    void prodFailsWithShortSecret() {
        prod().withPropertyValues("security.jwt.secret=" + SHORT_SECRET)
                .run(ctx -> {
                    assertThat(ctx).hasFailed();
                    assertThat(ctx.getStartupFailure()).rootCause()
                            .isInstanceOf(IllegalStateException.class)
                            .hasMessageContaining("too short")
                            .hasMessageNotContaining(SHORT_SECRET);
                });
    }

    @Test
    @DisplayName("prod: startup succeeds with a unique secret of at least 32 bytes (hex or Base64)")
    void prodStartsWithStrongSecret() {
        prod().withPropertyValues("security.jwt.secret=" + STRONG_SECRET)
                .run(ctx -> assertThat(ctx).hasNotFailed().hasSingleBean(JwtService.class));

        String base64 = Base64.getEncoder().encodeToString(new byte[48]).replace('A', 'Q');
        prod().withPropertyValues("security.jwt.secret=" + base64)
                .run(ctx -> assertThat(ctx).hasNotFailed());
    }

    @Test
    @DisplayName("without the prod profile the development default still works (local runs and tests)")
    void nonProdKeepsDevelopmentDefault() {
        runner.run(ctx -> assertThat(ctx).hasNotFailed().hasSingleBean(JwtService.class));
    }
}
