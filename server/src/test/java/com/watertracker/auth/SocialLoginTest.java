package com.watertracker.auth;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.watertracker.support.IntegrationTest;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;

class SocialLoginTest extends IntegrationTest {

    private ResultActions google(String idToken) throws Exception {
        return mvc.perform(post("/api/v1/auth/social/google").contentType(MediaType.APPLICATION_JSON)
                .content("{\"idToken\":\"" + idToken + "\"}"));
    }

    private ResultActions kakao(String accessToken) throws Exception {
        return mvc.perform(post("/api/v1/auth/social/kakao").contentType(MediaType.APPLICATION_JSON)
                .content("{\"accessToken\":\"" + accessToken + "\"}"));
    }

    @Test
    void 구글_첫_로그인은_사용자_프로필_배지를_만들고_토큰을_준다() throws Exception {
        googleVerifier.register("g-token",
                new SocialProfile("google", "g-sub-1", "g@gmail.com", "아주아주긴구글사용자이름입니다"));

        google("g-token")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.accessToken").isNotEmpty())
                .andExpect(jsonPath("$.refreshToken").isNotEmpty());

        assertThat(jdbc.queryForObject("select email from users", String.class)).isNull();
        assertThat(jdbc.queryForObject("select email_verified from users", Boolean.class)).isTrue();
        assertThat(jdbc.queryForObject("select email from user_identities", String.class)).isEqualTo("g@gmail.com");
        assertThat(jdbc.queryForObject("select nickname from profiles", String.class)).isEqualTo("아주아주긴구글사용자이름");
        assertThat(jdbc.queryForObject("select count(*) from badges", Integer.class)).isEqualTo(6);
    }

    @Test
    void 같은_구글_계정으로_다시_로그인하면_같은_사용자다() throws Exception {
        googleVerifier.register("g-token", new SocialProfile("google", "g-sub-1", "g@gmail.com", "g"));
        google("g-token").andExpect(status().isOk());
        google("g-token").andExpect(status().isOk());

        assertThat(jdbc.queryForObject("select count(*) from users", Integer.class)).isEqualTo(1);
    }

    @Test
    void 이메일이_같은_이메일_가입_계정과_자동으로_합치지_않는다() throws Exception {
        createVerifiedUser("same@gmail.com");
        googleVerifier.register("g-token", new SocialProfile("google", "g-sub-2", "same@gmail.com", "g"));

        google("g-token").andExpect(status().isOk());

        assertThat(jdbc.queryForObject("select count(*) from users", Integer.class)).isEqualTo(2);
    }

    @Test
    void 검증_실패_토큰은_401_INVALID_SOCIAL_TOKEN() throws Exception {
        google("unknown")
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("INVALID_SOCIAL_TOKEN"));
        kakao("unknown")
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("INVALID_SOCIAL_TOKEN"));
    }

    @Test
    void 카카오_닉네임이_없으면_사용자로_저장한다() throws Exception {
        kakaoVerifier.register("k-token", new SocialProfile("kakao", "12345", null, "  "));

        kakao("k-token").andExpect(status().isOk());

        assertThat(jdbc.queryForObject("select nickname from profiles", String.class)).isEqualTo("사용자");
        assertThat(jdbc.queryForObject("select provider from user_identities", String.class)).isEqualTo("kakao");
    }

    @Test
    void 구글과_카카오의_같은_사용자_ID는_다른_계정이다() throws Exception {
        googleVerifier.register("g-token", new SocialProfile("google", "777", null, "g"));
        kakaoVerifier.register("k-token", new SocialProfile("kakao", "777", null, "k"));

        google("g-token").andExpect(status().isOk());
        kakao("k-token").andExpect(status().isOk());

        assertThat(jdbc.queryForObject("select count(*) from users", Integer.class)).isEqualTo(2);
    }
}
