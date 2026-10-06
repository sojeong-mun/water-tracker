package com.watertracker.drinklog;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.watertracker.support.IntegrationTest;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

class DataResetApiTest extends IntegrationTest {

    @Test
    void 기록을_지우고_배지를_미달성으로_되돌리며_다른_사용자는_건드리지_않는다() throws Exception {
        TestUser user = createVerifiedUser("reset@test.com");
        TestUser other = createVerifiedUser("keep@test.com");
        for (TestUser who : new TestUser[] {user, other}) {
            mvc.perform(post("/api/v1/drink-logs").header("Authorization", bearer(who))
                            .contentType(MediaType.APPLICATION_JSON)
                            .content("{\"categoryId\":\"water\",\"amountMl\":2000}"))
                    .andExpect(status().isCreated());
        }

        mvc.perform(post("/api/v1/me/reset-data").header("Authorization", bearer(user)))
                .andExpect(status().isNoContent());

        assertThat(jdbc.queryForObject("select count(*) from drink_logs where user_id = ?", Integer.class, user.id()))
                .isZero();
        assertThat(jdbc.queryForObject(
                        "select count(*) from badges where user_id = ? and (achieved or achieved_at is not null)",
                        Integer.class, user.id()))
                .isZero();
        assertThat(jdbc.queryForObject("select count(*) from profiles where user_id = ?", Integer.class, user.id()))
                .isEqualTo(1);
        assertThat(jdbc.queryForObject("select count(*) from drink_logs where user_id = ?", Integer.class, other.id()))
                .isEqualTo(1);
        assertThat(jdbc.queryForObject("select count(*) from badges where user_id = ? and achieved", Integer.class,
                        other.id()))
                .isEqualTo(2);
    }
}
