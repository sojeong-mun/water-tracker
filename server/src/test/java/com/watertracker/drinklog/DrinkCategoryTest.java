package com.watertracker.drinklog;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.Arrays;
import org.junit.jupiter.api.Test;

class DrinkCategoryTest {

    @Test
    void 계수_1이면_그대로() {
        assertThat(DrinkCategory.WATER.effectiveMl(500)).isEqualTo(500);
    }

    @Test
    void 커피_계수_0_8을_적용한다() {
        assertThat(DrinkCategory.COFFEE.effectiveMl(355)).isEqualTo(284);
    }

    @Test
    void 소수점은_반올림한다() {
        assertThat(DrinkCategory.TEA.effectiveMl(355)).isEqualTo(320);
    }

    @Test
    void 모든_카테고리에서_effective는_amount_이하다() {
        // DB 제약 drink_logs_effective_check(effective_ml <= amount_ml)와 같은 조건
        for (DrinkCategory category : DrinkCategory.values()) {
            for (int amount : new int[] {1, 10, 199, 200, 355, 473, 999, DrinkCategory.MAX_AMOUNT_ML}) {
                int effective = category.effectiveMl(amount);
                assertThat(effective).as(category + " " + amount).isBetween(0, amount);
            }
        }
    }

    @Test
    void 카테고리_id는_DB_CHECK_제약과_같은_4종이다() {
        assertThat(Arrays.stream(DrinkCategory.values()).map(DrinkCategory::id).sorted())
                .containsExactly("coffee", "drink", "tea", "water");
    }

    @Test
    void id로_찾는다() {
        assertThat(DrinkCategory.fromId("tea")).contains(DrinkCategory.TEA);
        assertThat(DrinkCategory.fromId("milk")).isEmpty();
        assertThat(DrinkCategory.fromId(null)).isEmpty();
    }
}
