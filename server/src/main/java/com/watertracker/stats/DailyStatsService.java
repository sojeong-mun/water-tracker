package com.watertracker.stats;

import com.watertracker.drinklog.DrinkLogRepository;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
import org.springframework.stereotype.Service;

@Service
public class DailyStatsService {

    private final DrinkLogRepository drinkLogs;

    public DailyStatsService(DrinkLogRepository drinkLogs) {
        this.drinkLogs = drinkLogs;
    }

    /** 진행률 기준은 effective_ml 합계다 (스펙 7장, 웹의 amount_ml 기준과 의도적으로 다름). */
    public DailyStats load(UUID userId, int goalMl, LocalDate today) {
        List<DailyTotal> totals = drinkLogs.sumEffectiveByDate(userId);
        List<LocalDate> achievedAsc = totals.stream()
                .filter(t -> t.total() >= goalMl)
                .map(DailyTotal::logDate)
                .sorted()
                .toList();
        boolean todayAchieved = achievedAsc.contains(today);
        return new DailyStats(
                StreakCalculator.calc(achievedAsc, today),
                achievedAsc.size(),
                todayAchieved,
                drinkLogs.countByUserId(userId));
    }
}
