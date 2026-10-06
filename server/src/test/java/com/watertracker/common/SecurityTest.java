package com.watertracker.common;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.watertracker.auth.JwtService;
import com.watertracker.support.IntegrationTest;
import java.time.Duration;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

class SecurityTest extends IntegrationTest {

    @Autowired JwtService jwtService;

    @Test
    void 토큰이_없으면_401_UNAUTHORIZED() throws Exception {
        mvc.perform(get("/api/v1/me/anything"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("UNAUTHORIZED"));
    }

    @Test
    void 위조_토큰은_401_UNAUTHORIZED() throws Exception {
        mvc.perform(get("/api/v1/me/anything").header("Authorization", "Bearer not-a-jwt"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("UNAUTHORIZED"));
    }

    @Test
    void 만료된_토큰은_401_TOKEN_EXPIRED() throws Exception {
        String token = jwtService.issueAccessToken(UUID.randomUUID());
        clock.advance(Duration.ofMinutes(31));

        mvc.perform(get("/api/v1/me/anything").header("Authorization", "Bearer " + token))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("TOKEN_EXPIRED"));
    }

    @Test
    void 유효한_토큰이면_인증을_통과한다() throws Exception {
        String token = jwtService.issueAccessToken(UUID.randomUUID());

        mvc.perform(get("/api/v1/me/anything").header("Authorization", "Bearer " + token))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value("NOT_FOUND"));
    }

    @Test
    void auth_경로는_만료된_Bearer_헤더를_무시한다() throws Exception {
        String token = jwtService.issueAccessToken(UUID.randomUUID());
        clock.advance(Duration.ofMinutes(31));

        // 아직 없는 경로라 404여야 한다. 헤더를 해석했다면 401이 나온다.
        mvc.perform(get("/api/v1/auth/not-exist").header("Authorization", "Bearer " + token))
                .andExpect(status().isNotFound());
    }
}
