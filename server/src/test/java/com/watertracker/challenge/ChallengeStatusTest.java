package com.watertracker.challenge;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.LocalDate;
import org.junit.jupiter.api.Test;

class ChallengeStatusTest {

    private static final LocalDate START = LocalDate.parse("2026-10-07");
    private static final LocalDate END = LocalDate.parse("2026-10-13");

    @Test
    void 날짜로_상태를_계산한다() {
        assertThat(ChallengeStatus.of(START, END, LocalDate.parse("2026-10-06"))).isEqualTo(ChallengeStatus.UPCOMING);
        assertThat(ChallengeStatus.of(START, END, START)).isEqualTo(ChallengeStatus.ACTIVE);
        assertThat(ChallengeStatus.of(START, END, END)).isEqualTo(ChallengeStatus.ACTIVE);
        assertThat(ChallengeStatus.of(START, END, LocalDate.parse("2026-10-14"))).isEqualTo(ChallengeStatus.ENDED);
        assertThat(ChallengeStatus.ACTIVE.json()).isEqualTo("active");
    }
}
