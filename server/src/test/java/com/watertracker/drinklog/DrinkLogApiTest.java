package com.watertracker.drinklog;

import static org.hamcrest.Matchers.hasItem;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import com.watertracker.support.IntegrationTest;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;

class DrinkLogApiTest extends IntegrationTest {

    private TestUser user;

    @BeforeEach
    void setUp() {
        user = createVerifiedUser("d@test.com");
    }

    private ResultActions create(TestUser who, String body) throws Exception {
        return mvc.perform(post("/api/v1/drink-logs").header("Authorization", bearer(who))
                .contentType(MediaType.APPLICATION_JSON).content(body));
    }

    private String createAndGetId(String body) throws Exception {
        String json = create(user, body).andReturn().getResponse().getContentAsString();
        return JsonPath.read(json, "$.log.id");
    }

    @Test
    void 물을_기록하면_환산량과_KST_날짜를_서버가_계산한다() throws Exception {
        create(user, "{\"categoryId\":\"water\",\"amountMl\":500}")
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.log.amountMl").value(500))
                .andExpect(jsonPath("$.log.effectiveMl").value(500))
                .andExpect(jsonPath("$.log.logDate").value("2026-10-06"))
                .andExpect(jsonPath("$.log.loggedAt").value("2026-10-06T03:00:00Z"))
                .andExpect(jsonPath("$.newBadges[*].conditionType").value(hasItem("first_log")));
    }

    @Test
    void 커피는_계수_0_8을_적용한다() throws Exception {
        create(user, "{\"categoryId\":\"coffee\",\"amountMl\":355,\"subTypeId\":\"latte\",\"subTypeLabel\":\"라떼\"}")
                .andExpect(jsonPath("$.log.effectiveMl").value(284))
                .andExpect(jsonPath("$.log.subTypeId").value("latte"))
                .andExpect(jsonPath("$.log.subTypeLabel").value("라떼"));
    }

    @Test
    void KST_새벽_기록은_그날로_잡힌다() throws Exception {
        create(user, "{\"categoryId\":\"water\",\"amountMl\":200,\"loggedAt\":\"2026-10-06T00:30:00+09:00\"}")
                .andExpect(jsonPath("$.log.logDate").value("2026-10-06"))
                .andExpect(jsonPath("$.log.loggedAt").value("2026-10-05T15:30:00Z"));
    }

    @Test
    void 목표를_채우면_daily_goal_배지와_streak_1을_돌려준다() throws Exception {
        create(user, "{\"categoryId\":\"water\",\"amountMl\":2000}")
                .andExpect(jsonPath("$.streak").value(1))
                .andExpect(jsonPath("$.newBadges[*].label").value(hasItem("오늘도 마셔야지")));
    }

    @Test
    void 잘못된_입력은_400() throws Exception {
        create(user, "{\"categoryId\":\"water\",\"amountMl\":0}").andExpect(status().isBadRequest());
        create(user, "{\"categoryId\":\"water\",\"amountMl\":5001}").andExpect(status().isBadRequest());
        create(user, "{\"categoryId\":\"milk\",\"amountMl\":200}").andExpect(status().isBadRequest());
        create(user, "{\"categoryId\":\"water\",\"amountMl\":200,\"loggedAt\":\"어제\"}")
                .andExpect(status().isBadRequest());
        create(user, "{\"categoryId\":\"coffee\",\"amountMl\":200,\"subTypeLabel\":\"열세글자를넘는라벨입니다요\"}")
                .andExpect(status().isBadRequest());
    }

    @Test
    void 날짜별_조회는_그날_기록만_시간순으로_준다() throws Exception {
        create(user, "{\"categoryId\":\"water\",\"amountMl\":300,\"loggedAt\":\"2026-10-06T10:00:00+09:00\"}");
        create(user, "{\"categoryId\":\"water\",\"amountMl\":100,\"loggedAt\":\"2026-10-06T08:00:00+09:00\"}");
        create(user, "{\"categoryId\":\"water\",\"amountMl\":999,\"loggedAt\":\"2026-10-05T22:00:00+09:00\"}");

        mvc.perform(get("/api/v1/drink-logs").param("date", "2026-10-06").header("Authorization", bearer(user)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(2))
                .andExpect(jsonPath("$[0].amountMl").value(100))
                .andExpect(jsonPath("$[1].amountMl").value(300));
    }

    @Test
    void 기간_조회와_파라미터_검증() throws Exception {
        create(user, "{\"categoryId\":\"water\",\"amountMl\":300,\"loggedAt\":\"2026-10-01T10:00:00+09:00\"}");
        create(user, "{\"categoryId\":\"water\",\"amountMl\":300,\"loggedAt\":\"2026-10-06T10:00:00+09:00\"}");

        mvc.perform(get("/api/v1/drink-logs").param("from", "2026-09-30").param("to", "2026-10-06")
                        .header("Authorization", bearer(user)))
                .andExpect(jsonPath("$.length()").value(2));
        mvc.perform(get("/api/v1/drink-logs").header("Authorization", bearer(user)))
                .andExpect(status().isBadRequest());
        mvc.perform(get("/api/v1/drink-logs").param("from", "2026-10-06").param("to", "2026-10-01")
                        .header("Authorization", bearer(user)))
                .andExpect(status().isBadRequest());
        mvc.perform(get("/api/v1/drink-logs").param("from", "2026-01-01").param("to", "2026-10-06")
                        .header("Authorization", bearer(user)))
                .andExpect(status().isBadRequest());
    }

    @Test
    void 수정하면_환산량을_다시_계산하고_시각은_생략_시_유지한다() throws Exception {
        String id = createAndGetId("{\"categoryId\":\"water\",\"amountMl\":500,\"loggedAt\":\"2026-10-06T09:00:00+09:00\"}");

        mvc.perform(patch("/api/v1/drink-logs/" + id).header("Authorization", bearer(user))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"categoryId\":\"tea\",\"amountMl\":355}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.log.categoryId").value("tea"))
                .andExpect(jsonPath("$.log.effectiveMl").value(320))
                .andExpect(jsonPath("$.log.loggedAt").value("2026-10-06T00:00:00Z"));
    }

    @Test
    void 삭제하면_streak을_돌려준다() throws Exception {
        String id = createAndGetId("{\"categoryId\":\"water\",\"amountMl\":2000}");

        mvc.perform(delete("/api/v1/drink-logs/" + id).header("Authorization", bearer(user)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.streak").value(0));
    }

    @Test
    void 다른_사용자의_기록은_404() throws Exception {
        String id = createAndGetId("{\"categoryId\":\"water\",\"amountMl\":500}");
        TestUser other = createVerifiedUser("other@test.com");

        mvc.perform(patch("/api/v1/drink-logs/" + id).header("Authorization", bearer(other))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"categoryId\":\"water\",\"amountMl\":100}"))
                .andExpect(status().isNotFound());
        mvc.perform(delete("/api/v1/drink-logs/" + id).header("Authorization", bearer(other)))
                .andExpect(status().isNotFound());
    }

    @Test
    void 허용_범위를_벗어난_loggedAt은_400() throws Exception {
        create(user, "{\"categoryId\":\"water\",\"amountMl\":200,\"loggedAt\":\"2026-10-06T13:00:00+09:00\"}")
                .andExpect(status().isBadRequest());
        create(user, "{\"categoryId\":\"water\",\"amountMl\":200,\"loggedAt\":\"2019-12-31T12:00:00+09:00\"}")
                .andExpect(status().isBadRequest());
    }

    @Test
    void 허용_범위를_벗어난_조회_날짜는_400() throws Exception {
        mvc.perform(get("/api/v1/drink-logs").param("date", "1900-01-01").header("Authorization", bearer(user)))
                .andExpect(status().isBadRequest());
    }
}
