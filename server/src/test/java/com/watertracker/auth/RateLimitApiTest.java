package com.watertracker.auth;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.watertracker.support.IntegrationTest;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

class RateLimitApiTest extends IntegrationTest {

    @Test
    void 같은_이메일로_로그인을_10번_넘게_시도하면_429() throws Exception {
        String body = "{\"email\":\"x@test.com\",\"password\":\"wrong-password\"}";
        for (int i = 0; i < 10; i++) {
            mvc.perform(post("/api/v1/auth/login").contentType(MediaType.APPLICATION_JSON).content(body))
                    .andExpect(status().isUnauthorized());
        }
        mvc.perform(post("/api/v1/auth/login").contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.code").value("TOO_MANY_REQUESTS"));
    }

    @Test
    void 이메일을_바꿔도_같은_IP에서_50번_넘게_시도하면_429() throws Exception {
        for (int i = 0; i < 50; i++) {
            String body = "{\"email\":\"u" + i + "@test.com\",\"password\":\"wrong-password\"}";
            mvc.perform(post("/api/v1/auth/login").contentType(MediaType.APPLICATION_JSON).content(body))
                    .andExpect(status().isUnauthorized());
        }
        String body = "{\"email\":\"u50@test.com\",\"password\":\"wrong-password\"}";
        mvc.perform(post("/api/v1/auth/login").contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isTooManyRequests());
    }
}
