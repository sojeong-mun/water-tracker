package com.watertracker.auth;

import com.watertracker.auth.AuthDtos.TokenResponse;
import java.util.UUID;
import org.springframework.stereotype.Component;

@Component
public class TokenIssuer {

    private final JwtService jwtService;
    private final RefreshTokenService refreshTokenService;

    public TokenIssuer(JwtService jwtService, RefreshTokenService refreshTokenService) {
        this.jwtService = jwtService;
        this.refreshTokenService = refreshTokenService;
    }

    public TokenResponse issueFor(UUID userId) {
        return new TokenResponse(jwtService.issueAccessToken(userId), refreshTokenService.issue(userId));
    }

    public TokenResponse refresh(String rawRefresh) {
        RefreshTokenService.Rotation rotation = refreshTokenService.rotate(rawRefresh);
        return new TokenResponse(jwtService.issueAccessToken(rotation.userId()), rotation.refreshToken());
    }
}
