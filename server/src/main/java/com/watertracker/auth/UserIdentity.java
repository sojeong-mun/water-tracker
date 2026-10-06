package com.watertracker.auth;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "user_identities")
public class UserIdentity {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    private UUID userId;
    private String provider;
    private String providerUserId;
    private String email;
    private Instant createdAt;

    protected UserIdentity() {
    }

    public UserIdentity(UUID userId, String provider, String providerUserId, String email, Instant now) {
        this.userId = userId;
        this.provider = provider;
        this.providerUserId = providerUserId;
        this.email = email;
        this.createdAt = now;
    }

    public UUID getUserId() {
        return userId;
    }
}
