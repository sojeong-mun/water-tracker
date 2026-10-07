package com.watertracker.challenge;

import java.time.LocalDate;
import java.util.Locale;

public enum ChallengeStatus {
    UPCOMING, ACTIVE, ENDED;

    public static ChallengeStatus of(LocalDate start, LocalDate end, LocalDate today) {
        if (today.isBefore(start)) {
            return UPCOMING;
        }
        return today.isAfter(end) ? ENDED : ACTIVE;
    }

    public String json() {
        return name().toLowerCase(Locale.ROOT);
    }
}
