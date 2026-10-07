package com.watertracker.stats;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.watertracker.support.IntegrationTest;
import java.time.LocalDate;
import java.util.List;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

class DailyGoalSnapshotTest extends IntegrationTest {

    private TestUser user;

    @BeforeEach
    void setUp() {
        user = createVerifiedUser("goal@test.com");
    }

    private Integer snapshot(String date) {
        List<Integer> rows = jdbc.queryForList(
                "select goal_ml from daily_goals where user_id = ? and log_date = ?",
                Integer.class, user.id(), LocalDate.parse(date));
        return rows.isEmpty() ? null : rows.get(0);
    }

    private void postLog(String loggedAt) throws Exception {
        String body = loggedAt == null
                ? "{\"categoryId\":\"water\",\"amountMl\":300}"
                : "{\"categoryId\":\"water\",\"amountMl\":300,\"loggedAt\":\"" + loggedAt + "\"}";
        mvc.perform(post("/api/v1/drink-logs").header("Authorization", bearer(user))
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isCreated());
    }

    private void patchProfile(String body) throws Exception {
        mvc.perform(patch("/api/v1/me/profile").header("Authorization", bearer(user))
                        .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isOk());
    }

    @Test
    void 기록하면_그날_목표를_남긴다() throws Exception {
        postLog(null);

        assertThat(snapshot("2026-10-06")).isEqualTo(2000);
    }

    @Test
    void 지난_날_기록도_그날_행이_없으면_현재_목표로_남긴다() throws Exception {
        postLog("2026-10-04T10:00:00+09:00");

        assertThat(snapshot("2026-10-04")).isEqualTo(2000);
    }

    @Test
    void 목표를_바꾸면_오늘만_바뀌고_지난_날은_그대로다() throws Exception {
        postLog("2026-10-05T10:00:00+09:00");

        patchProfile("{\"goalIsManual\":true,\"dailyGoalMl\":2500}");

        assertThat(snapshot("2026-10-05")).isEqualTo(2000);
        assertThat(snapshot("2026-10-06")).isEqualTo(2500);
    }

    @Test
    void 이미_있는_날은_기록을_더해도_바뀌지_않는다() throws Exception {
        postLog("2026-10-05T10:00:00+09:00");
        patchProfile("{\"goalIsManual\":true,\"dailyGoalMl\":3000}");

        postLog("2026-10-05T11:00:00+09:00");

        assertThat(snapshot("2026-10-05")).isEqualTo(2000);
    }

    @Test
    void 목표가_그대로면_스냅샷을_만들지_않는다() throws Exception {
        patchProfile("{\"nickname\":\"새이름\"}");

        assertThat(snapshot("2026-10-06")).isNull();
    }

    @Test
    void 체중_변경으로_자동_목표가_바뀌어도_오늘을_갱신한다() throws Exception {
        patchProfile("{\"weightKg\":70}");

        assertThat(snapshot("2026-10-06")).isEqualTo(2310);
    }
}
