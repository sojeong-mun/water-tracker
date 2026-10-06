package com.watertracker.auth;

import com.watertracker.common.ApiException;
import com.watertracker.common.AppProperties;
import com.watertracker.common.ErrorCode;
import java.time.Clock;
import java.util.List;
import java.util.Set;
import org.springframework.security.oauth2.core.DelegatingOAuth2TokenValidator;
import org.springframework.security.oauth2.core.OAuth2Error;
import org.springframework.security.oauth2.core.OAuth2TokenValidator;
import org.springframework.security.oauth2.core.OAuth2TokenValidatorResult;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtException;
import org.springframework.security.oauth2.jwt.JwtTimestampValidator;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.stereotype.Component;

@Component
public class NimbusGoogleTokenVerifier implements GoogleTokenVerifier {

    private static final String JWK_SET_URI = "https://www.googleapis.com/oauth2/v3/certs";
    private static final Set<String> ISSUERS = Set.of("accounts.google.com", "https://accounts.google.com");

    private final NimbusJwtDecoder decoder;

    public NimbusGoogleTokenVerifier(AppProperties props, Clock clock) {
        List<String> allowedClientIds = props.google().clientIds();
        JwtTimestampValidator timestamp = new JwtTimestampValidator();
        timestamp.setClock(clock);
        OAuth2TokenValidator<Jwt> issuer = jwt -> ISSUERS.contains(jwt.getClaimAsString("iss"))
                ? OAuth2TokenValidatorResult.success()
                : OAuth2TokenValidatorResult.failure(new OAuth2Error("invalid_token", "issuer 불일치", null));
        // aud가 우리 앱 클라이언트 ID가 아니면 다른 앱에서 발급된 토큰을 재사용한 것이다
        OAuth2TokenValidator<Jwt> audience = jwt -> jwt.getAudience() != null
                        && jwt.getAudience().stream().anyMatch(allowedClientIds::contains)
                ? OAuth2TokenValidatorResult.success()
                : OAuth2TokenValidatorResult.failure(new OAuth2Error("invalid_token", "audience 불일치", null));

        this.decoder = NimbusJwtDecoder.withJwkSetUri(JWK_SET_URI).build();
        this.decoder.setJwtValidator(new DelegatingOAuth2TokenValidator<>(timestamp, issuer, audience));
    }

    @Override
    public SocialProfile verify(String idToken) {
        try {
            Jwt jwt = decoder.decode(idToken);
            boolean emailVerified = Boolean.TRUE.equals(jwt.getClaimAsBoolean("email_verified"));
            return new SocialProfile(
                    "google",
                    jwt.getSubject(),
                    emailVerified ? jwt.getClaimAsString("email") : null,
                    jwt.getClaimAsString("name"));
        } catch (JwtException e) {
            throw new ApiException(ErrorCode.INVALID_SOCIAL_TOKEN);
        }
    }
}
