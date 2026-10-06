package com.watertracker.drinklog;

import java.util.Arrays;
import java.util.Optional;

public enum DrinkCategory {
    WATER("water", 1.0),
    COFFEE("coffee", 0.8),
    TEA("tea", 0.9),
    DRINK("drink", 0.9);

    public static final int MAX_AMOUNT_ML = 5000;

    private final String id;
    private final double factor;

    DrinkCategory(String id, double factor) {
        this.id = id;
        this.factor = factor;
    }

    public String id() {
        return id;
    }

    public double factor() {
        return factor;
    }

    public int effectiveMl(int amountMl) {
        return (int) Math.round(amountMl * factor);
    }

    public static Optional<DrinkCategory> fromId(String id) {
        return Arrays.stream(values()).filter(c -> c.id.equals(id)).findFirst();
    }
}
