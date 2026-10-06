package com.watertracker.common;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;

public final class KstDates {

    public static final ZoneId ZONE = ZoneId.of("Asia/Seoul");

    private KstDates() {
    }

    public static LocalDate dateOf(Instant instant) {
        return LocalDate.ofInstant(instant, ZONE);
    }

    public static LocalDate today(Clock clock) {
        return dateOf(clock.instant());
    }
}
