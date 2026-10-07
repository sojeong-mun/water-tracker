package com.watertracker.challenge;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

@Entity
@Table(name = "challenges")
public class Challenge {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    private UUID groupId;
    private UUID creatorId;
    private String title;
    private String betText;
    private LocalDate startDate;
    private LocalDate endDate;
    private int targetDays;
    private Instant createdAt;

    protected Challenge() {
    }

    public static Challenge create(UUID groupId, UUID creatorId, String title, String betText, LocalDate startDate,
            LocalDate endDate, int targetDays, Instant now) {
        Challenge c = new Challenge();
        c.groupId = groupId;
        c.creatorId = creatorId;
        c.title = title;
        c.betText = betText;
        c.startDate = startDate;
        c.endDate = endDate;
        c.targetDays = targetDays;
        c.createdAt = now;
        return c;
    }

    public ChallengeStatus status(LocalDate today) {
        return ChallengeStatus.of(startDate, endDate, today);
    }

    public UUID getId() { return id; }
    public UUID getGroupId() { return groupId; }
    public String getTitle() { return title; }
    public String getBetText() { return betText; }
    public LocalDate getStartDate() { return startDate; }
    public LocalDate getEndDate() { return endDate; }
    public int getTargetDays() { return targetDays; }
}
