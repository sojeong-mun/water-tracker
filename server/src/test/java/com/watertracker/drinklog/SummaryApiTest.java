package com.watertracker.drinklog;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.watertracker.support.IntegrationTest;
import java.time.LocalDate;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class SummaryApiTest extends IntegrationTest {

    private TestUser user;

    @BeforeEach
    void setUp() {
        user = createVerifiedUser("s@test.com");
    }

    private void insertLog(String date, int amount, int effective) {
        jdbc.update("""
                insert into drink_logs (user_id, logged_at, category_id, amount_ml, effective_ml, log_date)
                values (?, now(), 'coffee', ?, ?, ?)
                """, user.id(), amount, effective, LocalDate.parse(date));
    }

    @Test
    void 날짜를_생략하면_KST_오늘_요약을_준다() throws Exception {
        insertLog("2026-10-06", 500, 400);
        insertLog("2026-10-05", 2000, 2000);

        mvc.perform(get("/api/v1/me/summary").header("Authorization", bearer(user)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.date").value("2026-10-06"))
                .andExpect(jsonPath("$.totalEffectiveMl").value(400))
                .andExpect(jsonPath("$.dailyGoalMl").value(2000))
                .andExpect(jsonPath("$.streak").value(1));
    }

    @Test
    void 지정한_날짜의_합계를_준다() throws Exception {
        insertLog("2026-10-01", 1000, 800);

        mvc.perform(get("/api/v1/me/summary").param("date", "2026-10-01").header("Authorization", bearer(user)))
                .andExpect(jsonPath("$.date").value("2026-10-01"))
                .andExpect(jsonPath("$.totalEffectiveMl").value(800));
    }

    @Test
    void 기록이_없으면_0() throws Exception {
        mvc.perform(get("/api/v1/me/summary").header("Authorization", bearer(user)))
                .andExpect(jsonPath("$.totalEffectiveMl").value(0))
                .andExpect(jsonPath("$.streak").value(0));
    }

    @Test
    void 잘못된_날짜_형식은_400() throws Exception {
        mvc.perform(get("/api/v1/me/summary").param("date", "2026/10/01").header("Authorization", bearer(user)))
                .andExpect(status().isBadRequest());
    }
}
