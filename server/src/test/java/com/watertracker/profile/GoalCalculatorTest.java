package com.watertracker.profile;

import static org.assertj.core.api.Assertions.assertThat;

import java.math.BigDecimal;
import org.junit.jupiter.api.Test;

class GoalCalculatorTest {

    @Test
    void 체중에_33을_곱한다() {
        assertThat(GoalCalculator.dailyGoal(new BigDecimal("60"))).isEqualTo(1980);
        assertThat(GoalCalculator.dailyGoal(new BigDecimal("70"))).isEqualTo(2310);
    }

    @Test
    void 자동_목표는_100에서_10000으로_제한한다() {
        assertThat(GoalCalculator.autoGoal(new BigDecimal("60"))).isEqualTo(1980);
        assertThat(GoalCalculator.autoGoal(new BigDecimal("400"))).isEqualTo(10000);
        assertThat(GoalCalculator.autoGoal(new BigDecimal("0.5"))).isEqualTo(100);
        assertThat(GoalCalculator.autoGoal(new BigDecimal("1E-10"))).isEqualTo(100);
    }

    @Test
    void 소수점은_반올림한다() {
        assertThat(GoalCalculator.dailyGoal(new BigDecimal("72.5"))).isEqualTo(2393);
        assertThat(GoalCalculator.dailyGoal(new BigDecimal("72.4"))).isEqualTo(2389);
    }
}
