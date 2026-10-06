package com.watertracker.drinklog;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

@Entity
@Table(name = "drink_logs")
public class DrinkLog {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    private UUID userId;
    private Instant loggedAt;
    private String categoryId;
    private int amountMl;
    private int effectiveMl;
    private LocalDate logDate;
    private String subTypeId;
    private String subTypeLabel;

    protected DrinkLog() {
    }

    public static DrinkLog create(UUID userId, String categoryId, int amountMl, int effectiveMl, Instant loggedAt,
            LocalDate logDate, String subTypeId, String subTypeLabel) {
        DrinkLog log = new DrinkLog();
        log.userId = userId;
        log.update(categoryId, amountMl, effectiveMl, loggedAt, logDate, subTypeId, subTypeLabel);
        return log;
    }

    public void update(String categoryId, int amountMl, int effectiveMl, Instant loggedAt, LocalDate logDate,
            String subTypeId, String subTypeLabel) {
        this.categoryId = categoryId;
        this.amountMl = amountMl;
        this.effectiveMl = effectiveMl;
        this.loggedAt = loggedAt;
        this.logDate = logDate;
        this.subTypeId = subTypeId;
        this.subTypeLabel = subTypeLabel;
    }

    public UUID getId() { return id; }
    public UUID getUserId() { return userId; }
    public Instant getLoggedAt() { return loggedAt; }
    public String getCategoryId() { return categoryId; }
    public int getAmountMl() { return amountMl; }
    public int getEffectiveMl() { return effectiveMl; }
    public LocalDate getLogDate() { return logDate; }
    public String getSubTypeId() { return subTypeId; }
    public String getSubTypeLabel() { return subTypeLabel; }
}
