package com.watertracker.stats;

import java.time.LocalDate;

public record DailyTotal(LocalDate logDate, Long total) {
}
