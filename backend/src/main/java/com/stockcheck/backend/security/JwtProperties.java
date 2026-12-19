package com.stockcheck.backend.security;

import org.springframework.beans.factory.InitializingBean;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.context.EnvironmentAware;
import org.springframework.core.env.Environment;
import org.springframework.core.env.Profiles;
import org.springframework.stereotype.Component;

@Component
@ConfigurationProperties(prefix = "security.jwt")
public class JwtProperties implements EnvironmentAware, InitializingBean {

    /** Profile in which the application refuses to start with a weak or default secret. */
    public static final String PRODUCTION_PROFILE = "prod";

    /**
     * Secret key for HMAC-SHA signing.
     */
    private String secret = JwtSecrets.DEVELOPMENT_DEFAULT;

    /**
     * Expiration duration in milliseconds (default 24h = 86400000 ms).
     */
    private long expirationMs = 86400000L;

    private Environment environment;

    public String getSecret() {
        return secret;
    }

    public void setSecret(String secret) {
        this.secret = secret;
    }

    public long getExpirationMs() {
        return expirationMs;
    }

    public void setExpirationMs(long expirationMs) {
        this.expirationMs = expirationMs;
    }

    @Override
    public void setEnvironment(Environment environment) {
        this.environment = environment;
    }

    /**
     * Runs after the properties are bound and before any bean that depends on them
     * (such as {@link JwtService}) is created, so a misconfigured production
     * instance fails at startup instead of issuing tokens.
     */
    @Override
    public void afterPropertiesSet() {
        if (environment != null && environment.acceptsProfiles(Profiles.of(PRODUCTION_PROFILE))) {
            JwtSecrets.requireProductionGrade(secret);
        }
    }
}
