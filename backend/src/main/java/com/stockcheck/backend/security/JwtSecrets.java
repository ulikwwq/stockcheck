package com.stockcheck.backend.security;

import io.jsonwebtoken.io.Decoders;

import java.nio.charset.StandardCharsets;
import java.util.HexFormat;

/**
 * Decoding and production checks for the JWT signing secret.
 *
 * <p>The secret may be given as hex, Base64 or plain text; {@link #decode(String)}
 * is the single place that turns it into key bytes, so the length check below
 * measures exactly the key that {@link JwtService} signs with.
 */
public final class JwtSecrets {

    /** Development-only default, also used in application.yaml. Must never reach production. */
    public static final String DEVELOPMENT_DEFAULT =
            "404E635266556A586E3272357538782F413F4428472B4B6250645367566B5970";

    /** HS256 needs at least 256 bits of key material. */
    public static final int MIN_KEY_BYTES = 32;

    private JwtSecrets() {
    }

    public static byte[] decode(String secret) {
        try {
            return HexFormat.of().parseHex(secret);
        } catch (IllegalArgumentException notHex) {
            try {
                return Decoders.BASE64.decode(secret);
            } catch (RuntimeException notBase64) {
                return secret.getBytes(StandardCharsets.UTF_8);
            }
        }
    }

    /**
     * Fails if the secret is missing, equal to the development default, or shorter
     * than {@link #MIN_KEY_BYTES}. The message never contains the secret itself.
     */
    public static void requireProductionGrade(String secret) {
        if (secret == null || secret.isBlank()) {
            throw new IllegalStateException("JWT_SECRET is not set. Configure a random secret of at least "
                    + MIN_KEY_BYTES + " bytes for the prod profile.");
        }
        if (secret.trim().equalsIgnoreCase(DEVELOPMENT_DEFAULT)) {
            throw new IllegalStateException("JWT_SECRET uses the development default from application.yaml. "
                    + "Configure a unique random secret for the prod profile.");
        }
        int keyBytes = decode(secret).length;
        if (keyBytes < MIN_KEY_BYTES) {
            throw new IllegalStateException("JWT_SECRET is too short: " + keyBytes + " bytes, at least "
                    + MIN_KEY_BYTES + " bytes are required for the prod profile.");
        }
    }
}
