package com.watertracker.auth;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.watertracker.profile.Profile;
import com.watertracker.profile.ProfileRepository;
import com.watertracker.support.IntegrationTest;
import java.time.Instant;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.dao.DataIntegrityViolationException;

class SchemaTest extends IntegrationTest {

    @Autowired UserRepository users;
    @Autowired ProfileRepository profiles;

    @Test
    void 배지_테이블이_제거된다() {
        Integer count = jdbc.queryForObject(
                "select count(*) from information_schema.tables where table_name in ('badges', 'badge_templates')",
                Integer.class);
        assertThat(count).isZero();
    }

    @Test
    void 사용자와_프로필을_저장하고_조회한다() {
        Instant now = Instant.parse("2026-10-06T03:00:00Z");
        User user = users.saveAndFlush(User.emailUser("a@test.com", "hash", false, now));
        profiles.saveAndFlush(Profile.create(user.getId(), "테스터", null, now));

        Profile profile = profiles.findByUserId(user.getId()).orElseThrow();
        assertThat(profile.getDailyGoalMl()).isEqualTo(2000);
        assertThat(profile.getWeightKg()).isEqualByComparingTo("60");
    }

    @Test
    void 기록량_CHECK_제약이_동작한다() {
        User user = users.saveAndFlush(User.emailUser("b@test.com", "hash", false, Instant.now()));
        assertThatThrownBy(() -> jdbc.update(
                        "insert into drink_logs (user_id, category_id, amount_ml, effective_ml, log_date) values (?, 'water', 0, 0, '2026-10-06')",
                        user.getId()))
                .isInstanceOf(DataIntegrityViolationException.class);
    }

    @Test
    void 이메일_없는_소셜_사용자를_여러_명_저장할_수_있다() {
        users.saveAndFlush(User.socialUser(Instant.now()));
        users.saveAndFlush(User.socialUser(Instant.now()));
        assertThat(users.count()).isEqualTo(2);
    }
}
