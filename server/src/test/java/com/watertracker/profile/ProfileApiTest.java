package com.watertracker.profile;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.watertracker.support.IntegrationTest;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;

class ProfileApiTest extends IntegrationTest {

    private TestUser user;

    @BeforeEach
    void setUp() {
        user = createVerifiedUser("p@test.com");
    }

    private ResultActions patchProfile(String body) throws Exception {
        return mvc.perform(patch("/api/v1/me/profile").header("Authorization", bearer(user))
                .contentType(MediaType.APPLICATION_JSON).content(body));
    }

    @Test
    void 가입_직후_기본값을_조회한다() throws Exception {
        mvc.perform(get("/api/v1/me/profile").header("Authorization", bearer(user)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.nickname").value("테스터"))
                .andExpect(jsonPath("$.weightKg").value(60))
                .andExpect(jsonPath("$.dailyGoalMl").value(2000))
                .andExpect(jsonPath("$.goalIsManual").value(false))
                .andExpect(jsonPath("$.notiEnabled").value(false))
                .andExpect(jsonPath("$.notiStart").value("08:00"))
                .andExpect(jsonPath("$.notiEnd").value("22:00"))
                .andExpect(jsonPath("$.notiIntervalMin").value(60));
    }

    @Test
    void 닉네임은_trim해서_저장하고_목표는_바꾸지_않는다() throws Exception {
        patchProfile("{\"nickname\":\"  새닉네임  \"}")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.nickname").value("새닉네임"))
                .andExpect(jsonPath("$.dailyGoalMl").value(2000));
    }

    @Test
    void 공백_닉네임은_400() throws Exception {
        patchProfile("{\"nickname\":\"   \"}")
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"));
    }

    @Test
    void 자동_목표에서_체중을_바꾸면_목표를_다시_계산한다() throws Exception {
        patchProfile("{\"weightKg\":70}")
                .andExpect(jsonPath("$.weightKg").value(70))
                .andExpect(jsonPath("$.dailyGoalMl").value(2310));
    }

    @Test
    void 수동_목표는_체중이_바뀌어도_유지한다() throws Exception {
        patchProfile("{\"goalIsManual\":true,\"dailyGoalMl\":2500}")
                .andExpect(jsonPath("$.goalIsManual").value(true))
                .andExpect(jsonPath("$.dailyGoalMl").value(2500));
        patchProfile("{\"weightKg\":80}")
                .andExpect(jsonPath("$.dailyGoalMl").value(2500));
    }

    @Test
    void 자동으로_되돌리면_체중으로_다시_계산한다() throws Exception {
        patchProfile("{\"goalIsManual\":true,\"dailyGoalMl\":2500}");
        patchProfile("{\"goalIsManual\":false}")
                .andExpect(jsonPath("$.goalIsManual").value(false))
                .andExpect(jsonPath("$.dailyGoalMl").value(1980));
    }

    @Test
    void 알림_설정을_바꾼다() throws Exception {
        patchProfile("{\"notiEnabled\":true,\"notiStart\":\"23:00\",\"notiEnd\":\"01:00\",\"notiIntervalMin\":30}")
                .andExpect(jsonPath("$.notiEnabled").value(true))
                .andExpect(jsonPath("$.notiStart").value("23:00"))
                .andExpect(jsonPath("$.notiEnd").value("01:00"))
                .andExpect(jsonPath("$.notiIntervalMin").value(30));
    }

    @Test
    void 잘못된_값은_400() throws Exception {
        patchProfile("{\"wakeTime\":\"25:00\"}").andExpect(status().isBadRequest());
        patchProfile("{\"gender\":\"x\"}").andExpect(status().isBadRequest());
        patchProfile("{\"notiIntervalMin\":0}").andExpect(status().isBadRequest());
        patchProfile("{\"weightKg\":0}").andExpect(status().isBadRequest());
        patchProfile("{\"dailyGoalMl\":50}").andExpect(status().isBadRequest());
    }

    @Test
    void 자동_목표의_최댓값은_10000으로_제한한다() throws Exception {
        patchProfile("{\"weightKg\":400}")
                .andExpect(jsonPath("$.weightKg").value(400))
                .andExpect(jsonPath("$.dailyGoalMl").value(10000));
    }

    @Test
    void 자동_목표의_최솟값은_100으로_제한한다() throws Exception {
        patchProfile("{\"weightKg\":1}")
                .andExpect(jsonPath("$.weightKg").value(1))
                .andExpect(jsonPath("$.dailyGoalMl").value(100));
    }
}
