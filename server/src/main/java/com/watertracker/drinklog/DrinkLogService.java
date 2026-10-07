package com.watertracker.drinklog;

import com.watertracker.badge.BadgeEvaluation;
import com.watertracker.badge.BadgeService;
import com.watertracker.common.ApiException;
import com.watertracker.common.ErrorCode;
import com.watertracker.common.KstDates;
import com.watertracker.drinklog.DrinkLogDtos.DrinkLogRequest;
import com.watertracker.stats.DailyGoalService;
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

    public record Change(DrinkLog log, BadgeEvaluation evaluation) {
    }

    private static final long MAX_RANGE_DAYS = 62;
    private static final Duration FUTURE_TOLERANCE = Duration.ofMinutes(5);
    private static final Instant MIN_LOGGED_AT = OffsetDateTime.parse("2020-01-01T00:00:00+09:00").toInstant();

    private final DrinkLogRepository drinkLogs;
    private final BadgeService badgeService;
    private final DailyGoalService dailyGoalService;
    private final Clock clock;

    public DrinkLogService(DrinkLogRepository drinkLogs, BadgeService badgeService,
            DailyGoalService dailyGoalService, Clock clock) {
        this.drinkLogs = drinkLogs;
        this.badgeService = badgeService;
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
        return new Change(log, badgeService.evaluate(userId));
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
        return new Change(log, badgeService.evaluate(userId));
    }

    /** 이미 달성한 배지는 기록을 지워도 회수하지 않는다 (웹과 동일). */
    @Transactional
    public int delete(UUID userId, UUID id) {
        drinkLogs.delete(find(userId, id));
        drinkLogs.flush();
        return badgeService.evaluate(userId).streak();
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
