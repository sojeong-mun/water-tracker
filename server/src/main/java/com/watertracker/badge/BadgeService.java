package com.watertracker.badge;

import com.watertracker.common.KstDates;
import com.watertracker.profile.ProfileService;
import com.watertracker.stats.DailyStats;
import com.watertracker.stats.DailyStatsService;
import java.time.Clock;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class BadgeService {

    private final BadgeRepository badges;
    private final ProfileService profileService;
    private final DailyStatsService dailyStatsService;
    private final Clock clock;

    public BadgeService(BadgeRepository badges, ProfileService profileService, DailyStatsService dailyStatsService,
            Clock clock) {
        this.badges = badges;
        this.profileService = profileService;
        this.dailyStatsService = dailyStatsService;
        this.clock = clock;
    }

    @Transactional(readOnly = true)
    public List<Badge> list(UUID userId) {
        return badges.findByUserIdOrderBySortOrderAsc(userId);
    }

    /** 기록 변경과 같은 트랜잭션에서 호출해야 방금 저장한 기록이 집계에 포함된다. */
    @Transactional
    public BadgeEvaluation evaluate(UUID userId) {
        int goalMl = profileService.get(userId).getDailyGoalMl();
        DailyStats stats = dailyStatsService.load(userId, goalMl, KstDates.today(clock));
        Instant now = clock.instant();

        List<Badge> achieved = badges.findByUserIdAndAchievedFalse(userId).stream()
                .filter(b -> valueFor(b.getConditionType(), stats) >= b.getConditionValue())
                .toList();
        achieved.forEach(b -> b.achieve(now));
        return new BadgeEvaluation(stats.streak(), achieved);
    }

    private static long valueFor(String conditionType, DailyStats stats) {
        return switch (conditionType) {
            case "first_log" -> stats.totalLogs();
            case "daily_goal" -> stats.todayAchieved() ? 1 : 0;
            case "streak" -> stats.streak();
            case "total_days" -> stats.totalDays();
            default -> 0;
        };
    }
}
