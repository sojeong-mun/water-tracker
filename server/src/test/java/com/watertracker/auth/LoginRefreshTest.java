package com.watertracker.auth;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import com.watertracker.support.IntegrationTest;
import java.time.Duration;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;

class LoginRefreshTest extends IntegrationTest {

    private ResultActions login(String email, String password) throws Exception {
        return mvc.perform(post("/api/v1/auth/login").contentType(MediaType.APPLICATION_JSON)
                .content("{\"email\":\"" + email + "\",\"password\":\"" + password + "\"}"));
    }

    private ResultActions refresh(String refreshToken) throws Exception {
        return mvc.perform(post("/api/v1/auth/refresh").contentType(MediaType.APPLICATION_JSON)
                .content("{\"refreshToken\":\"" + refreshToken + "\"}"));
    }

    private static String read(ResultActions result, String path) throws Exception {
        return JsonPath.read(result.andReturn().getResponse().getContentAsString(), path);
    }

    @Test
    void 미인증_계정은_403_EMAIL_NOT_VERIFIED() throws Exception {
        accountService.createEmailUser("u@test.com", "password123", "u", null, false);
        login("u@test.com", "password123")
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value("EMAIL_NOT_VERIFIED"));
    }

    @Test
    void 인증된_계정은_토큰을_받고_보호된_API를_통과한다() throws Exception {
        createVerifiedUser("ok@test.com");
        ResultActions result = login("OK@test.com", "password123").andExpect(status().isOk());
        String access = read(result, "$.accessToken");

        // 아직 없는 경로라 404. 인증이 실패했다면 401이다.
        mvc.perform(get("/api/v1/me/anything").header("Authorization", "Bearer " + access))
                .andExpect(status().isNotFound());
    }

    @Test
    void 비밀번호가_틀리거나_없는_이메일이면_401_INVALID_CREDENTIALS() throws Exception {
        createVerifiedUser("ok@test.com");
        login("ok@test.com", "wrong-password")
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("INVALID_CREDENTIALS"));
        login("nobody@test.com", "password123")
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("INVALID_CREDENTIALS"));
    }

    @Test
    void 비밀번호가_72바이트를_넘으면_401_INVALID_CREDENTIALS() throws Exception {
        createVerifiedUser("long@test.com");
        login("long@test.com", "가".repeat(25))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("INVALID_CREDENTIALS"));
    }

    @Test
    void refresh는_새_토큰을_주고_이전_토큰을_폐기한다() throws Exception {
        createVerifiedUser("r@test.com");
        String first = read(login("r@test.com", "password123"), "$.refreshToken");

        String second = read(refresh(first).andExpect(status().isOk()), "$.refreshToken");

        // 폐기된 토큰 재사용 = 탈취 의심 → 사용자의 refresh 전체 폐기
        refresh(first)
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("INVALID_REFRESH_TOKEN"));
        refresh(second)
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("INVALID_REFRESH_TOKEN"));
    }

    @Test
    void refresh는_14일_후_만료된다() throws Exception {
        createVerifiedUser("x@test.com");
        String token = read(login("x@test.com", "password123"), "$.refreshToken");
        clock.advance(Duration.ofDays(14).plusSeconds(1));

        refresh(token).andExpect(status().isUnauthorized());
    }

    @Test
    void 로그아웃하면_refresh를_쓸_수_없다() throws Exception {
        createVerifiedUser("o@test.com");
        String token = read(login("o@test.com", "password123"), "$.refreshToken");

        mvc.perform(post("/api/v1/auth/logout").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"refreshToken\":\"" + token + "\"}"))
                .andExpect(status().isNoContent());
        refresh(token).andExpect(status().isUnauthorized());
    }

    @Test
    void 만료된_access를_헤더에_달아도_refresh는_동작한다() throws Exception {
        createVerifiedUser("h@test.com");
        ResultActions result = login("h@test.com", "password123");
        String access = read(result, "$.accessToken");
        String token = read(result, "$.refreshToken");
        clock.advance(Duration.ofMinutes(31));

        mvc.perform(post("/api/v1/auth/refresh").header("Authorization", "Bearer " + access)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"refreshToken\":\"" + token + "\"}"))
                .andExpect(status().isOk());
    }
}
