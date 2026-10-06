package com.watertracker.auth;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.containsString;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.watertracker.support.IntegrationTest;
import java.time.Duration;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

class SignupFlowTest extends IntegrationTest {

    private void signup(String body) throws Exception {
        mvc.perform(post("/api/v1/auth/signup").contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isCreated());
    }

    @Test
    void 가입하면_사용자_프로필_배지가_생기고_인증_메일이_발송된다() throws Exception {
        signup("""
                {"email":"New@Test.com","password":"password123","nickname":" 물요정 ","weightKg":70,"marketingConsent":true}
                """);

        assertThat(jdbc.queryForObject("select email from users", String.class)).isEqualTo("new@test.com");
        assertThat(jdbc.queryForObject("select email_verified from users", Boolean.class)).isFalse();
        assertThat(jdbc.queryForObject("select marketing_consent from users", Boolean.class)).isTrue();
        assertThat(jdbc.queryForObject("select nickname from profiles", String.class)).isEqualTo("물요정");
        assertThat(jdbc.queryForObject("select daily_goal_ml from profiles", Integer.class)).isEqualTo(2310);
        assertThat(jdbc.queryForObject("select count(*) from badges", Integer.class)).isEqualTo(6);
        assertThat(mailer.sent()).hasSize(1);
        assertThat(mailer.sent().get(0).to()).isEqualTo("new@test.com");
        assertThat(mailer.sent().get(0).link()).startsWith("http://localhost:8080/api/v1/auth/verify?token=");
    }

    @Test
    void 체중이_너무_크면_목표는_10000으로_제한된다() throws Exception {
        signup("""
                {"email":"b@test.com","password":"password123","nickname":"b","weightKg":400,"marketingConsent":false}
                """);
        assertThat(jdbc.queryForObject("select daily_goal_ml from profiles", Integer.class)).isEqualTo(10000);
    }

    @Test
    void 체중_없이_가입하면_목표는_2000() throws Exception {
        signup("""
                {"email":"a@test.com","password":"password123","nickname":"a","marketingConsent":false}
                """);
        assertThat(jdbc.queryForObject("select daily_goal_ml from profiles", Integer.class)).isEqualTo(2000);
    }

    @Test
    void 대소문자만_다른_이메일은_중복으로_409() throws Exception {
        signup("""
                {"email":"dup@test.com","password":"password123","nickname":"a","marketingConsent":false}
                """);
        mvc.perform(post("/api/v1/auth/signup").contentType(MediaType.APPLICATION_JSON).content("""
                        {"email":"DUP@test.com","password":"password123","nickname":"b","marketingConsent":false}
                        """))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("EMAIL_ALREADY_EXISTS"));
    }

    @Test
    void 비밀번호가_8자_미만이면_400() throws Exception {
        mvc.perform(post("/api/v1/auth/signup").contentType(MediaType.APPLICATION_JSON).content("""
                        {"email":"a@test.com","password":"short","nickname":"a","marketingConsent":false}
                        """))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
                .andExpect(jsonPath("$.fieldErrors.password").exists());
    }

    @Test
    void 닉네임이_12자를_넘으면_400() throws Exception {
        mvc.perform(post("/api/v1/auth/signup").contentType(MediaType.APPLICATION_JSON).content("""
                        {"email":"a@test.com","password":"password123","nickname":"열세글자닉네임입니다요요요","marketingConsent":false}
                        """))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.fieldErrors.nickname").exists());
    }

    @Test
    void 인증_링크를_열면_인증되고_재사용은_실패한다() throws Exception {
        signup("""
                {"email":"v@test.com","password":"password123","nickname":"v","marketingConsent":false}
                """);
        String token = mailer.lastToken();

        mvc.perform(get("/api/v1/auth/verify").param("token", token))
                .andExpect(status().isOk())
                .andExpect(content().string(containsString("인증이 완료되었습니다")));
        assertThat(jdbc.queryForObject("select email_verified from users", Boolean.class)).isTrue();

        mvc.perform(get("/api/v1/auth/verify").param("token", token))
                .andExpect(status().isOk())
                .andExpect(content().string(containsString("유효하지 않거나 만료된")));
    }

    @Test
    void 인증_링크는_24시간_후_만료된다() throws Exception {
        signup("""
                {"email":"e@test.com","password":"password123","nickname":"e","marketingConsent":false}
                """);
        clock.advance(Duration.ofHours(24).plusSeconds(1));

        mvc.perform(get("/api/v1/auth/verify").param("token", mailer.lastToken()))
                .andExpect(content().string(containsString("유효하지 않거나 만료된")));
        assertThat(jdbc.queryForObject("select email_verified from users", Boolean.class)).isFalse();
    }

    @Test
    void 재발송은_1분_내_재요청이면_204지만_메일은_보내지_않는다() throws Exception {
        signup("""
                {"email":"r@test.com","password":"password123","nickname":"r","marketingConsent":false}
                """);

        mvc.perform(post("/api/v1/auth/resend-verification").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"email\":\"r@test.com\"}"))
                .andExpect(status().isNoContent());
        assertThat(mailer.sent()).hasSize(1);

        clock.advance(Duration.ofSeconds(61));
        mvc.perform(post("/api/v1/auth/resend-verification").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"email\":\"r@test.com\"}"))
                .andExpect(status().isNoContent());
        assertThat(mailer.sent()).hasSize(2);
    }

    @Test
    void 비밀번호가_72바이트를_넘으면_400() throws Exception {
        mvc.perform(post("/api/v1/auth/signup").contentType(MediaType.APPLICATION_JSON).content("""
                        {"email":"a@test.com","password":"%s","nickname":"a","marketingConsent":false}
                        """.formatted("가".repeat(25))))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value("VALIDATION_ERROR"));
    }

    @Test
    void 없는_이메일로_재발송하면_204지만_메일은_보내지_않는다() throws Exception {
        mvc.perform(post("/api/v1/auth/resend-verification").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"email\":\"nobody@test.com\"}"))
                .andExpect(status().isNoContent());
        assertThat(mailer.sent()).isEmpty();
    }
}
