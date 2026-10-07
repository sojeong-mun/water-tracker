package com.watertracker.stats;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.LocalDate;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.Test;

class MemberHistoryTest {

    private static LocalDate d(String value) {
        return LocalDate.parse(value);
    }

    private static MemberHistory history(int currentGoal, Map<LocalDate, Long> totals, Map<LocalDate, Integer> snapshots) {
        return new MemberHistory(UUID.randomUUID(), "가", currentGoal, totals, snapshots);
    }

    @Test
    void 스냅샷이_있으면_그_목표로_판정한다() {
        MemberHistory h = history(3000, Map.of(d("2026-10-05"), 2000L), Map.of(d("2026-10-05"), 2000));

        assertThat(h.judgedGoal(d("2026-10-05"))).isEqualTo(2000);
        assertThat(h.achieved(d("2026-10-05"))).isTrue();
    }

    @Test
    void 스냅샷이_없으면_현재_목표로_판정한다() {
        MemberHistory h = history(3000, Map.of(d("2026-10-05"), 2000L), Map.of());

        assertThat(h.judgedGoal(d("2026-10-05"))).isEqualTo(3000);
        assertThat(h.achieved(d("2026-10-05"))).isFalse();
    }

    @Test
    void 판정_목표는_1000ml_밑으로_내려가지_않는다() {
        MemberHistory h = history(500, Map.of(d("2026-10-05"), 800L), Map.of(d("2026-10-04"), 100));

        assertThat(h.judgedGoal(d("2026-10-05"))).isEqualTo(1000);
        assertThat(h.judgedGoal(d("2026-10-04"))).isEqualTo(1000);
        assertThat(h.achieved(d("2026-10-05"))).isFalse();
    }

    @Test
    void 달성률은_1을_넘지_않고_기록_없는_날은_0() {
        MemberHistory h = history(2000, Map.of(d("2026-10-05"), 3000L), Map.of());

        assertThat(h.rate(d("2026-10-05"))).isEqualTo(1.0);
        assertThat(h.rate(d("2026-10-06"))).isZero();
        assertThat(h.total(d("2026-10-06"))).isZero();
    }

    @Test
    void 기간_달성_일수와_평균_달성률() {
        MemberHistory h = history(2000, Map.of(
                d("2026-10-05"), 2000L,
                d("2026-10-06"), 1000L,
                d("2026-10-01"), 2000L), Map.of());

        assertThat(h.achievedDays(d("2026-10-05"), d("2026-10-07"))).isEqualTo(1);
        assertThat(h.averageRate(d("2026-10-05"), d("2026-10-06"))).isEqualTo(0.75);
        assertThat(h.averageRate(d("2026-10-06"), d("2026-10-05"))).isZero();
    }

    @Test
    void streak은_판정_목표_기준으로_센다() {
        MemberHistory h = history(500, Map.of(
                d("2026-10-04"), 1200L,
                d("2026-10-05"), 600L,
                d("2026-10-06"), 1000L), Map.of());

        assertThat(h.streak(d("2026-10-06"))).isEqualTo(1);
    }

    @Test
    void 퍼센트는_내림() {
        assertThat(GroupJudge.percent(0.999)).isEqualTo(99);
        assertThat(GroupJudge.percent(0.29)).isEqualTo(29);
        assertThat(GroupJudge.percent(1.0)).isEqualTo(100);
    }
}
