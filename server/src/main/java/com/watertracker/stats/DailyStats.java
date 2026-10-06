package com.watertracker.stats;

public record DailyStats(int streak, int totalDays, boolean todayAchieved, long totalLogs) {
}
