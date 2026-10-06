package com.watertracker.stats;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.LocalDate;
import java.util.Arrays;
import java.util.List;
import org.junit.jupiter.api.Test;

class StreakCalculatorTest {

    private static List<LocalDate> dates(String... values) {
        return Arrays.stream(values).map(LocalDate::parse).toList();
    }

    private static LocalDate d(String value) {
        return LocalDate.parse(value);
    }

    @Test
    void 달성일이_없으면_0() {
        assertThat(StreakCalculator.calc(List.of(), d("2026-08-31"))).isZero();
    }

    @Test
    void 오늘_하루만_달성했으면_1() {
        assertThat(StreakCalculator.calc(dates("2026-08-31"), d("2026-08-31"))).isEqualTo(1);
    }

    @Test
    void 연속_3일이면_3() {
        assertThat(StreakCalculator.calc(dates("2026-08-29", "2026-08-30", "2026-08-31"), d("2026-08-31")))
                .isEqualTo(3);
    }

    @Test
    void 중간에_하루_빠지면_그_이후만_센다() {
        List<LocalDate> achieved =
                dates("2026-08-25", "2026-08-26", "2026-08-28", "2026-08-29", "2026-08-30", "2026-08-31");
        assertThat(StreakCalculator.calc(achieved, d("2026-08-31"))).isEqualTo(4);
    }

    @Test
    void 마지막_달성일이_어제면_연속을_유지한다() {
        assertThat(StreakCalculator.calc(dates("2026-08-29", "2026-08-30"), d("2026-08-31"))).isEqualTo(2);
    }

    @Test
    void 마지막_달성일이_이틀_전이면_끊긴_것으로_본다() {
        assertThat(StreakCalculator.calc(dates("2026-08-28", "2026-08-29"), d("2026-08-31"))).isZero();
    }

    @Test
    void 월을_넘는_연속을_이어서_센다() {
        assertThat(StreakCalculator.calc(dates("2026-08-30", "2026-08-31", "2026-09-01"), d("2026-09-01")))
                .isEqualTo(3);
    }

    @Test
    void 연도를_넘는_연속을_이어서_센다() {
        assertThat(StreakCalculator.calc(dates("2026-12-30", "2026-12-31", "2027-01-01"), d("2027-01-01")))
                .isEqualTo(3);
    }

    @Test
    void 윤년_2월_29일을_건너뛰지_않는다() {
        assertThat(StreakCalculator.calc(dates("2028-02-28", "2028-02-29", "2028-03-01"), d("2028-03-01")))
                .isEqualTo(3);
        assertThat(StreakCalculator.calc(dates("2028-02-28", "2028-03-01"), d("2028-03-01"))).isEqualTo(1);
    }

    @Test
    void 아주_오래된_달성_기록만_있으면_0() {
        assertThat(StreakCalculator.calc(dates("2026-01-01", "2026-01-02"), d("2026-08-31"))).isZero();
    }
}
