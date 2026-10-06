package com.watertracker.profile;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.Pattern;
import java.math.BigDecimal;

public final class ProfileDtos {

    static final String HH_MM = "^([01]\\d|2[0-3]):[0-5]\\d$";
    public static final int MIN_GOAL_ML = 100;
    public static final int MAX_GOAL_ML = 10000;

    private ProfileDtos() {
    }

    public record ProfileResponse(
            String nickname,
            BigDecimal weightKg,
            String gender,
            String wakeTime,
            String sleepTime,
            int dailyGoalMl,
            boolean goalIsManual,
            boolean notiEnabled,
            String notiStart,
            String notiEnd,
            int notiIntervalMin) {

        public static ProfileResponse from(Profile p) {
            return new ProfileResponse(p.getNickname(), p.getWeightKg(), p.getGender(), p.getWakeTime(),
                    p.getSleepTime(), p.getDailyGoalMl(), p.isGoalIsManual(), p.isNotiEnabled(), p.getNotiStart(),
                    p.getNotiEnd(), p.getNotiIntervalMin());
        }
    }

    public record ProfileUpdateRequest(
            String nickname,
            @DecimalMin(value = "0", inclusive = false) @DecimalMax("500") BigDecimal weightKg,
            @Pattern(regexp = "male|female") String gender,
            @Pattern(regexp = HH_MM) String wakeTime,
            @Pattern(regexp = HH_MM) String sleepTime,
            @Min(100) @Max(10000) Integer dailyGoalMl,
            Boolean goalIsManual,
            Boolean notiEnabled,
            @Pattern(regexp = HH_MM) String notiStart,
            @Pattern(regexp = HH_MM) String notiEnd,
            @Min(1) @Max(1440) Integer notiIntervalMin) {
    }
}
