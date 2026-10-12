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

    /** 진행률 기준은 effective_ml 합계다 (스펙 7장, 웹도 같은 기준). */
    public int streak(UUID userId, int goalMl, LocalDate today) {
        List<LocalDate> achievedAsc = drinkLogs.sumEffectiveByDate(userId).stream()
                .filter(t -> t.total() >= goalMl)
                .map(DailyTotal::logDate)
                .sorted()
                .toList();
        return StreakCalculator.calc(achievedAsc, today);
    }
}
