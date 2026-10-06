package com.watertracker.badge;

import static org.assertj.core.api.Assertions.assertThat;

import com.watertracker.support.IntegrationTest;
import java.time.LocalDate;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

class BadgeServiceTest extends IntegrationTest {

    // MutableClock.DEFAULT(2026-10-06T03:00Z)는 KST 2026-10-06 12:00
    private static final LocalDate TODAY = LocalDate.parse("2026-10-06");

    @Autowired BadgeService badgeService;

    private UUID userId;

    @BeforeEach
    void setUp() {
        userId = createVerifiedUser("b@test.com").id();
    }

    private void insertLog(LocalDate date, String category, int amount, int effective) {
        jdbc.update("""
                insert into drink_logs (user_id, logged_at, category_id, amount_ml, effective_ml, log_date)
                values (?, now(), ?, ?, ?, ?)
                """, userId, category, amount, effective, date);
    }

    private BadgeEvaluation evaluate() {
        return badgeService.evaluate(userId);
    }

    @Test
    void 첫_기록이면_first_log만_달성한다() {
        insertLog(TODAY, "water", 100, 100);

        BadgeEvaluation result = evaluate();

        assertThat(result.newBadges()).extracting(Badge::getConditionType).containsExactly("first_log");
        assertThat(result.streak()).isZero();
    }

    @Test
    void 오늘_effective_합계가_목표_이상이면_daily_goal을_달성한다() {
        insertLog(TODAY, "water", 1500, 1500);
        insertLog(TODAY, "water", 500, 500);

        BadgeEvaluation result = evaluate();

        assertThat(result.newBadges()).extracting(Badge::getConditionType)
                .containsExactlyInAnyOrder("first_log", "daily_goal");
        assertThat(result.streak()).isEqualTo(1);
    }

    @Test
    void amount가_목표여도_effective가_모자라면_달성하지_않는다() {
        insertLog(TODAY, "coffee", 2000, 1600);

        BadgeEvaluation result = evaluate();

        assertThat(result.newBadges()).extracting(Badge::getConditionType).containsExactly("first_log");
    }

    @Test
    void 연속_5일_달성이면_streak_5_배지를_달성한다() {
        for (int i = 4; i >= 0; i--) {
            insertLog(TODAY.minusDays(i), "water", 2000, 2000);
        }

        BadgeEvaluation result = evaluate();

        assertThat(result.streak()).isEqualTo(5);
        assertThat(result.newBadges()).extracting(Badge::getLabel)
                .containsExactlyInAnyOrder("이제 마셔야지", "오늘도 마셔야지", "계속 마셔야지");
    }

    @Test
    void 이미_달성한_배지는_다시_돌려주지_않는다() {
        insertLog(TODAY, "water", 100, 100);
        evaluate();

        insertLog(TODAY, "water", 100, 100);
        assertThat(evaluate().newBadges()).isEmpty();
    }
}
