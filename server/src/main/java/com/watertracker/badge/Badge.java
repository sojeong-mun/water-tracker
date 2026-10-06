package com.watertracker.badge;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "badges")
public class Badge {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    private UUID userId;
    private String label;
    private String description;
    private String conditionType;
    private int conditionValue;
    private boolean achieved;
    private Instant achievedAt;
    private int sortOrder;

    protected Badge() {
    }

    public void achieve(Instant now) {
        this.achieved = true;
        this.achievedAt = now;
    }

    public UUID getId() { return id; }
    public String getLabel() { return label; }
    public String getDescription() { return description; }
    public String getConditionType() { return conditionType; }
    public int getConditionValue() { return conditionValue; }
    public boolean isAchieved() { return achieved; }
    public Instant getAchievedAt() { return achievedAt; }
    public int getSortOrder() { return sortOrder; }
}
