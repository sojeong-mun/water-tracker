package com.watertracker.profile;

import java.math.BigDecimal;
import java.math.RoundingMode;

public final class GoalCalculator {

    public static final int DEFAULT_GOAL_ML = 2000;
    public static final BigDecimal DEFAULT_WEIGHT_KG = new BigDecimal("60");

    private static final BigDecimal ML_PER_KG = new BigDecimal("33");

    private GoalCalculator() {
    }

    public static int dailyGoal(BigDecimal weightKg) {
        return weightKg.multiply(ML_PER_KG).setScale(0, RoundingMode.HALF_UP).intValueExact();
    }
}
