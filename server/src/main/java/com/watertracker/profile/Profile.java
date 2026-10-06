package com.watertracker.profile;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "profiles")
public class Profile {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    private UUID userId;
    private BigDecimal weightKg;
    private String gender;
    private String wakeTime;
    private String sleepTime;
    private int dailyGoalMl;
    private boolean goalIsManual;
    private String nickname;
    private boolean notiEnabled;
    private String notiStart;
    private String notiEnd;
    private int notiIntervalMin;
    private Instant createdAt;

    protected Profile() {
    }

    /** 체중 미입력 가입은 웹과 같이 체중 60kg·목표 2000ml로 시작한다. */
    public static Profile create(UUID userId, String nickname, BigDecimal weightKgOrNull, Instant now) {
        Profile p = new Profile();
        p.userId = userId;
        p.nickname = nickname;
        p.weightKg = weightKgOrNull != null ? weightKgOrNull : GoalCalculator.DEFAULT_WEIGHT_KG;
        p.dailyGoalMl = weightKgOrNull != null ? GoalCalculator.dailyGoal(weightKgOrNull) : GoalCalculator.DEFAULT_GOAL_ML;
        p.gender = "male";
        p.wakeTime = "07:00";
        p.sleepTime = "23:00";
        p.notiStart = "08:00";
        p.notiEnd = "22:00";
        p.notiIntervalMin = 60;
        p.createdAt = now;
        return p;
    }

    public UUID getUserId() { return userId; }
    public BigDecimal getWeightKg() { return weightKg; }
    public void setWeightKg(BigDecimal weightKg) { this.weightKg = weightKg; }
    public String getGender() { return gender; }
    public void setGender(String gender) { this.gender = gender; }
    public String getWakeTime() { return wakeTime; }
    public void setWakeTime(String wakeTime) { this.wakeTime = wakeTime; }
    public String getSleepTime() { return sleepTime; }
    public void setSleepTime(String sleepTime) { this.sleepTime = sleepTime; }
    public int getDailyGoalMl() { return dailyGoalMl; }
    public void setDailyGoalMl(int dailyGoalMl) { this.dailyGoalMl = dailyGoalMl; }
    public boolean isGoalIsManual() { return goalIsManual; }
    public void setGoalIsManual(boolean goalIsManual) { this.goalIsManual = goalIsManual; }
    public String getNickname() { return nickname; }
    public void setNickname(String nickname) { this.nickname = nickname; }
    public boolean isNotiEnabled() { return notiEnabled; }
    public void setNotiEnabled(boolean notiEnabled) { this.notiEnabled = notiEnabled; }
    public String getNotiStart() { return notiStart; }
    public void setNotiStart(String notiStart) { this.notiStart = notiStart; }
    public String getNotiEnd() { return notiEnd; }
    public void setNotiEnd(String notiEnd) { this.notiEnd = notiEnd; }
    public int getNotiIntervalMin() { return notiIntervalMin; }
    public void setNotiIntervalMin(int notiIntervalMin) { this.notiIntervalMin = notiIntervalMin; }
}
