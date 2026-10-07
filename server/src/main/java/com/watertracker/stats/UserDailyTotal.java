package com.watertracker.stats;

import java.time.LocalDate;
import java.util.UUID;

public record UserDailyTotal(UUID userId, LocalDate logDate, Long total) {
}
