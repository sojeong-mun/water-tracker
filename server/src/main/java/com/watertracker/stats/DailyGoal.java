package com.watertracker.stats;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.LocalDate;
import java.util.UUID;

/** 쓰기는 DailyGoalRepository의 on conflict 쿼리로만 한다. */
@Entity
@Table(name = "daily_goals")
public class DailyGoal {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    private UUID userId;
    private LocalDate logDate;
    private int goalMl;

    protected DailyGoal() {
    }

    public UUID getUserId() { return userId; }
    public LocalDate getLogDate() { return logDate; }
    public int getGoalMl() { return goalMl; }
}
