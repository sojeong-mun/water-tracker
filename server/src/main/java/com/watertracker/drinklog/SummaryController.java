package com.watertracker.drinklog;

import com.watertracker.common.ApiException;
import com.watertracker.common.CurrentUser;
import com.watertracker.common.ErrorCode;
import com.watertracker.common.KstDates;
import com.watertracker.profile.ProfileService;
import com.watertracker.stats.DailyStatsService;
import java.time.Clock;
import java.time.LocalDate;
import java.time.format.DateTimeParseException;
import java.util.UUID;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class SummaryController {

    public record SummaryResponse(String date, long totalEffectiveMl, int dailyGoalMl, int streak) {
    }

    private static final LocalDate MIN_DATE = LocalDate.of(2020, 1, 1);
    private static final LocalDate MAX_DATE = LocalDate.of(2100, 12, 31);

    private final DrinkLogRepository drinkLogs;
    private final ProfileService profileService;
    private final DailyStatsService dailyStatsService;
    private final Clock clock;

    public SummaryController(DrinkLogRepository drinkLogs, ProfileService profileService,
            DailyStatsService dailyStatsService, Clock clock) {
        this.drinkLogs = drinkLogs;
        this.profileService = profileService;
        this.dailyStatsService = dailyStatsService;
        this.clock = clock;
    }

    @GetMapping("/api/v1/me/summary")
    @Transactional(readOnly = true)
    public SummaryResponse summary(@AuthenticationPrincipal Jwt jwt, @RequestParam(required = false) String date) {
        UUID userId = CurrentUser.id(jwt);
        LocalDate today = KstDates.today(clock);
        LocalDate target = date == null ? today : parseDate(date);
        int goalMl = profileService.get(userId).getDailyGoalMl();
        Long total = drinkLogs.sumEffectiveOn(userId, target);
        int streak = dailyStatsService.load(userId, goalMl, today).streak();
        return new SummaryResponse(target.toString(), total == null ? 0 : total, goalMl, streak);
    }

    static LocalDate parseDate(String value) {
        LocalDate parsed;
        try {
            parsed = LocalDate.parse(value);
        } catch (DateTimeParseException e) {
            throw new ApiException(ErrorCode.VALIDATION_ERROR);
        }
        if (parsed.isBefore(MIN_DATE) || parsed.isAfter(MAX_DATE)) {
            throw new ApiException(ErrorCode.VALIDATION_ERROR);
        }
        return parsed;
    }
}
