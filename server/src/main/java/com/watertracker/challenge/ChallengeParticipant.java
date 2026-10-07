package com.watertracker.challenge;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

/** 쓰기는 ChallengeParticipantRepository의 쿼리로만 한다. */
@Entity
@Table(name = "challenge_participants")
public class ChallengeParticipant {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    private UUID challengeId;
    private UUID userId;
    private Instant joinedAt;

    protected ChallengeParticipant() {
    }

    public UUID getUserId() { return userId; }
}
