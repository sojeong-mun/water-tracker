package com.watertracker.stats;

import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.List;

public final class StreakCalculator {

    private StreakCalculator() {
    }

    /**
     * 마지막 달성일이 오늘도 어제도 아니면 끊긴 것으로 본다.
     * 오늘 아직 목표 전인 상태를 0으로 떨어뜨리면 하루 중에 연속일이 사라졌다 되살아나기 때문이다 (웹 streak.ts와 동일).
     *
     * @param achievedAsc 오름차순, 중복 없는 목표 달성일
     */
    public static int calc(List<LocalDate> achievedAsc, LocalDate today) {
        if (achievedAsc.isEmpty()) {
            return 0;
        }
        LocalDate last = achievedAsc.get(achievedAsc.size() - 1);
        if (ChronoUnit.DAYS.between(last, today) > 1) {
            return 0;
        }
        int streak = 1;
        for (int i = achievedAsc.size() - 1; i > 0; i--) {
            if (ChronoUnit.DAYS.between(achievedAsc.get(i - 1), achievedAsc.get(i)) == 1) {
                streak++;
            } else {
                break;
            }
        }
        return streak;
    }
}
