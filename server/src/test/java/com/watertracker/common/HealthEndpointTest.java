package com.watertracker.common;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.watertracker.auth.JwtService;
import com.watertracker.support.IntegrationTest;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

class HealthEndpointTest extends IntegrationTest {

    @Autowired JwtService jwtService;

    @Test
    void 헬스는_인증_없이_UP() throws Exception {
        mvc.perform(get("/actuator/health"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("UP"))
                .andExpect(jsonPath("$.components").doesNotExist());
    }

    @Test
    void 헬스_외_actuator는_노출하지_않는다() throws Exception {
        mvc.perform(get("/actuator/env")).andExpect(status().isUnauthorized());
        mvc.perform(get("/actuator/info")).andExpect(status().isUnauthorized());
    }

    @Test
    void 유효한_토큰이어도_헬스_외_actuator는_노출하지_않는다() throws Exception {
        String token = jwtService.issueAccessToken(UUID.randomUUID());

        mvc.perform(get("/actuator/env").header("Authorization", "Bearer " + token))
                .andExpect(status().is4xxClientError());
        mvc.perform(get("/actuator/info").header("Authorization", "Bearer " + token))
                .andExpect(status().is4xxClientError());
    }
}
