package com.watertracker.stats;

import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Map;
import java.util.UUID;

public record MemberHistory(
        UUID userId,
        String nickname,
        int currentGoalMl,
        Map<LocalDate, Long> totals,
        Map<LocalDate, Integer> snapshots) {

    public long total(LocalDate date) {
        return totals.getOrDefault(date, 0L);
    }

    public int judgedGoal(LocalDate date) {
        return GroupJudge.judgedGoal(snapshots.get(date), currentGoalMl);
    }

    public boolean achieved(LocalDate date) {
        return total(date) >= judgedGoal(date);
    }

    public double rate(LocalDate date) {
        return GroupJudge.rate(total(date), judgedGoal(date));
    }

    public int achievedDays(LocalDate from, LocalDate to) {
        return (int) totals.keySet().stream()
                .filter(d -> !d.isBefore(from) && !d.isAfter(to))
                .filter(this::achieved)
                .count();
    }

    public double averageRate(LocalDate from, LocalDate to) {
        if (to.isBefore(from)) {
            return 0;
        }
        long days = ChronoUnit.DAYS.between(from, to) + 1;
        double sum = 0;
        for (LocalDate d = from; !d.isAfter(to); d = d.plusDays(1)) {
            sum += rate(d);
        }
        return sum / days;
    }

    public int streak(LocalDate today) {
        List<LocalDate> achievedAsc = totals.keySet().stream()
                .filter(d -> !d.isAfter(today))
                .filter(this::achieved)
                .sorted()
                .toList();
        return StreakCalculator.calc(achievedAsc, today);
    }
}
