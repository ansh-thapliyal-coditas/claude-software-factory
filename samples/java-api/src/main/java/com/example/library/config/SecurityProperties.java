package com.example.library.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * Credentials for the built-in API users. Passwords are supplied through environment
 * variables; when left blank a random password is generated at startup.
 */
@ConfigurationProperties(prefix = "app.security")
public record SecurityProperties(
        String userUsername,
        String userPassword,
        String adminUsername,
        String adminPassword) {
}
