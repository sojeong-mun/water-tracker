package com.watertracker.drinklog;

import com.watertracker.common.ApiException;
import com.watertracker.common.ErrorCode;
import com.watertracker.common.KstDates;
import com.watertracker.drinklog.DrinkLogDtos.DrinkLogRequest;
import com.watertracker.profile.ProfileService;
import com.watertracker.stats.DailyGoalService;
import com.watertracker.stats.DailyStatsService;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.time.format.DateTimeParseException;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class DrinkLogService {

    public record Change(DrinkLog log, int streak) {
    }

    private static final long MAX_RANGE_DAYS = 62;
    private static final Duration FUTURE_TOLERANCE = Duration.ofMinutes(5);
    private static final Instant MIN_LOGGED_AT = OffsetDateTime.parse("2020-01-01T00:00:00+09:00").toInstant();

    private final DrinkLogRepository drinkLogs;
    private final ProfileService profileService;
    private final DailyStatsService dailyStatsService;
    private final DailyGoalService dailyGoalService;
    private final Clock clock;

    public DrinkLogService(DrinkLogRepository drinkLogs, ProfileService profileService,
            DailyStatsService dailyStatsService, DailyGoalService dailyGoalService, Clock clock) {
        this.drinkLogs = drinkLogs;
        this.profileService = profileService;
        this.dailyStatsService = dailyStatsService;
        this.dailyGoalService = dailyGoalService;
        this.clock = clock;
    }

    @Transactional
    public Change create(UUID userId, DrinkLogRequest req) {
        Instant loggedAt = req.loggedAt() == null ? clock.instant() : parseLoggedAt(req.loggedAt());
        DrinkCategory category = category(req.categoryId());
        DrinkLog log = drinkLogs.saveAndFlush(DrinkLog.create(userId, category.id(), req.amountMl(),
                category.effectiveMl(req.amountMl()), loggedAt, KstDates.dateOf(loggedAt),
                blankToNull(req.subTypeId()), blankToNull(req.subTypeLabel())));
        dailyGoalService.ensure(userId, log.getLogDate());
        return new Change(log, streak(userId));
    }

    @Transactional
    public Change update(UUID userId, UUID id, DrinkLogRequest req) {
        DrinkLog log = find(userId, id);
        Instant loggedAt = req.loggedAt() == null ? log.getLoggedAt() : parseLoggedAt(req.loggedAt());
        DrinkCategory category = category(req.categoryId());
        log.update(category.id(), req.amountMl(), category.effectiveMl(req.amountMl()), loggedAt,
                KstDates.dateOf(loggedAt), blankToNull(req.subTypeId()), blankToNull(req.subTypeLabel()));
        drinkLogs.flush();
        dailyGoalService.ensure(userId, log.getLogDate());
        return new Change(log, streak(userId));
    }

    @Transactional
    public int delete(UUID userId, UUID id) {
        drinkLogs.delete(find(userId, id));
        drinkLogs.flush();
        return streak(userId);
    }

    /** 기록 변경과 같은 트랜잭션에서 호출해야 방금 저장한 기록이 집계에 포함된다. */
    private int streak(UUID userId) {
        int goalMl = profileService.get(userId).getDailyGoalMl();
        return dailyStatsService.streak(userId, goalMl, KstDates.today(clock));
    }

    @Transactional(readOnly = true)
    public List<DrinkLog> findByDate(UUID userId, LocalDate date) {
        return drinkLogs.findByUserIdAndLogDateOrderByLoggedAtAsc(userId, date);
    }

    @Transactional(readOnly = true)
    public List<DrinkLog> findByRange(UUID userId, LocalDate from, LocalDate to) {
        if (from.isAfter(to) || ChronoUnit.DAYS.between(from, to) > MAX_RANGE_DAYS) {
            throw new ApiException(ErrorCode.VALIDATION_ERROR);
        }
        return drinkLogs.findByUserIdAndLogDateBetweenOrderByLoggedAtAsc(userId, from, to);
    }

    private DrinkLog find(UUID userId, UUID id) {
        return drinkLogs.findByIdAndUserId(id, userId).orElseThrow(() -> new ApiException(ErrorCode.NOT_FOUND));
    }

    private static DrinkCategory category(String id) {
        return DrinkCategory.fromId(id).orElseThrow(() -> new ApiException(ErrorCode.VALIDATION_ERROR));
    }

    private Instant parseLoggedAt(String value) {
        Instant parsed;
        try {
            parsed = OffsetDateTime.parse(value).toInstant();
        } catch (DateTimeParseException e) {
            throw new ApiException(ErrorCode.VALIDATION_ERROR);
        }
        if (parsed.isBefore(MIN_LOGGED_AT) || parsed.isAfter(clock.instant().plus(FUTURE_TOLERANCE))) {
            throw new ApiException(ErrorCode.VALIDATION_ERROR);
        }
        return parsed;
    }

    private static String blankToNull(String value) {
        return value == null || value.isBlank() ? null : value.trim();
    }
}
