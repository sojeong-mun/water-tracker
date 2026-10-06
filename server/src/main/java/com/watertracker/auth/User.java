package com.watertracker.auth;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "users")
public class User {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    private String email;
    private String passwordHash;
    private boolean emailVerified;
    private boolean marketingConsent;
    private Instant createdAt;

    protected User() {
    }

    public static User emailUser(String email, String passwordHash, boolean marketingConsent, Instant now) {
        User user = new User();
        user.email = email;
        user.passwordHash = passwordHash;
        user.marketingConsent = marketingConsent;
        user.createdAt = now;
        return user;
    }

    public static User socialUser(Instant now) {
        User user = new User();
        user.emailVerified = true;
        user.createdAt = now;
        return user;
    }

    public void markEmailVerified() {
        this.emailVerified = true;
    }

    public UUID getId() {
        return id;
    }

    public String getEmail() {
        return email;
    }

    public String getPasswordHash() {
        return passwordHash;
    }

    public boolean isEmailVerified() {
        return emailVerified;
    }
}
