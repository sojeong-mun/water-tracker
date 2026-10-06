package com.watertracker.support;

import com.watertracker.TestcontainersConfiguration;
import com.watertracker.auth.AccountService;
import com.watertracker.auth.JwtService;
import com.watertracker.auth.User;
import java.nio.charset.StandardCharsets;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

@SpringBootTest
@ActiveProfiles("test")
@Import({TestcontainersConfiguration.class, TestFakesConfig.class})
public abstract class IntegrationTest {

    public record TestUser(UUID id, String accessToken) {
    }

    @Autowired
    protected WebApplicationContext context;

    @Autowired
    protected JdbcTemplate jdbc;

    @Autowired
    protected MutableClock clock;

    @Autowired
    protected FakeVerificationMailer mailer;

    @Autowired
    protected FakeGoogleTokenVerifier googleVerifier;

    @Autowired
    protected FakeKakaoTokenVerifier kakaoVerifier;

    @Autowired
    protected AccountService accountService;

    @Autowired
    protected JwtService jwtService;

    @Autowired
    protected com.watertracker.common.RateLimiter rateLimiter;

    protected MockMvc mvc;

    @BeforeEach
    void setUpIntegrationBase() {
        mvc = MockMvcBuilders.webAppContextSetup(context)
                .apply(SecurityMockMvcConfigurers.springSecurity())
                .defaultResponseCharacterEncoding(StandardCharsets.UTF_8)
                .build();
        clock.reset();
        mailer.clear();
        googleVerifier.clear();
        kakaoVerifier.clear();
        rateLimiter.reset();
        jdbc.execute("TRUNCATE TABLE users CASCADE");
    }

    protected TestUser createVerifiedUser(String email) {
        User user = accountService.createEmailUser(email, "password123", "테스터", null, false);
        jdbc.update("update users set email_verified = true where id = ?", user.getId());
        return new TestUser(user.getId(), jwtService.issueAccessToken(user.getId()));
    }

    protected static String bearer(TestUser user) {
        return "Bearer " + user.accessToken();
    }
}
