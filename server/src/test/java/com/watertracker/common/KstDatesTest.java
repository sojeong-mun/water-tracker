package com.watertracker.common;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;
import org.junit.jupiter.api.Test;

class KstDatesTest {

    // UTC 기준 날짜를 쓰면 KST 00:00~08:59 기록이 전날로 밀린다. 이 경계를 고정한다.
    @Test
    void KST_자정은_그날이다() {
        assertThat(KstDates.dateOf(Instant.parse("2026-08-30T15:00:00Z"))).isEqualTo(LocalDate.parse("2026-08-31"));
    }

    @Test
    void KST_오전_8시대는_그날이다() {
        assertThat(KstDates.dateOf(Instant.parse("2026-08-30T23:59:00Z"))).isEqualTo(LocalDate.parse("2026-08-31"));
    }

    @Test
    void KST_자정_직전은_그날이다() {
        assertThat(KstDates.dateOf(Instant.parse("2026-08-31T14:59:59Z"))).isEqualTo(LocalDate.parse("2026-08-31"));
    }

    @Test
    void KST_다음날_자정은_다음날이다() {
        assertThat(KstDates.dateOf(Instant.parse("2026-08-31T15:00:00Z"))).isEqualTo(LocalDate.parse("2026-09-01"));
    }

    @Test
    void today는_Clock을_KST로_해석한다() {
        Clock clock = Clock.fixed(Instant.parse("2026-10-05T16:30:00Z"), ZoneOffset.UTC);
        assertThat(KstDates.today(clock)).isEqualTo(LocalDate.parse("2026-10-06"));
    }
}
