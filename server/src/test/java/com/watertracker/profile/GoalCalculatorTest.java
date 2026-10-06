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
    void 소수점은_반올림한다() {
        assertThat(GoalCalculator.dailyGoal(new BigDecimal("72.5"))).isEqualTo(2393);
        assertThat(GoalCalculator.dailyGoal(new BigDecimal("72.4"))).isEqualTo(2389);
    }
}
