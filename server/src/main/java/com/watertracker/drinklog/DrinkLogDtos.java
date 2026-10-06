package com.watertracker.drinklog;

import com.watertracker.badge.BadgeResponse;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

public final class DrinkLogDtos {

    private DrinkLogDtos() {
    }

    /** 생성·수정 공용. 수정도 전체 필드를 받는다(세부 종류 null = 지움). loggedAt만 생략 시 생성은 현재 시각, 수정은 기존 값. */
    public record DrinkLogRequest(
            @NotNull @Pattern(regexp = "water|coffee|tea|drink") String categoryId,
            @NotNull @Min(1) @Max(DrinkCategory.MAX_AMOUNT_ML) Integer amountMl,
            String loggedAt,
            @Size(max = 40) String subTypeId,
            @Size(max = 12) String subTypeLabel) {
    }

    public record DrinkLogResponse(
            UUID id,
            String categoryId,
            int amountMl,
            int effectiveMl,
            String loggedAt,
            String logDate,
            String subTypeId,
            String subTypeLabel) {

        public static DrinkLogResponse from(DrinkLog log) {
            return new DrinkLogResponse(log.getId(), log.getCategoryId(), log.getAmountMl(), log.getEffectiveMl(),
                    log.getLoggedAt().toString(), log.getLogDate().toString(), log.getSubTypeId(),
                    log.getSubTypeLabel());
        }
    }

    public record DrinkLogChangeResponse(DrinkLogResponse log, int streak, List<BadgeResponse> newBadges) {
    }

    public record StreakResponse(int streak) {
    }
}
