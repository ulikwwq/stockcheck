package com.stockcheck.backend.config;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;

import static org.assertj.core.api.Assertions.assertThat;

class CorsConfigTest {

    private final CorsConfig corsConfig = new CorsConfig();

    @Test
    @DisplayName("CORS allows Flutter Web on dynamic localhost and 127.0.0.1 ports while preserving production origins")
    void shouldAllowFlutterWebOnDynamicLocalhostPort() {
        CorsConfigurationSource source = corsConfig.corsConfigurationSource();
        MockHttpServletRequest request = new MockHttpServletRequest();
        request.setRequestURI("/api/v1/auth/login");

        CorsConfiguration config = source.getCorsConfiguration(request);
        assertThat(config).isNotNull();

        // Flutter Web on dynamic ports
        assertThat(config.checkOrigin("http://localhost:16797")).isEqualTo("http://localhost:16797");
        assertThat(config.checkOrigin("http://127.0.0.1:16797")).isEqualTo("http://127.0.0.1:16797");
        assertThat(config.checkOrigin("http://localhost:3000")).isEqualTo("http://localhost:3000");

        // Preserved production & existing development origins
        assertThat(config.checkOrigin("https://stockcheck-alpha.vercel.app")).isEqualTo("https://stockcheck-alpha.vercel.app");
        assertThat(config.checkOrigin("http://localhost:5173")).isEqualTo("http://localhost:5173");

        // Unauthorized origins are rejected
        assertThat(config.checkOrigin("https://unauthorized-domain.com")).isNull();

        // Preflight, credentials, and headers validation
        assertThat(config.getAllowCredentials()).isTrue();
        assertThat(config.getAllowedMethods()).contains("GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS");
        assertThat(config.getAllowedHeaders()).contains("*");
        assertThat(config.checkHeaders(java.util.List.of("Authorization", "Content-Type"))).contains("Authorization", "Content-Type");
    }
}

