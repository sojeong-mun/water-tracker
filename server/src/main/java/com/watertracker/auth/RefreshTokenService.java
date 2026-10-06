package com.watertracker.auth;

import com.watertracker.common.ApiException;
import com.watertracker.common.AppProperties;
import com.watertracker.common.ErrorCode;
import java.time.Clock;
import java.time.Instant;
import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

// 재사용 감지 시 전체 폐기를 커밋한 뒤 예외를 던져야 하므로 ApiException에는 롤백하지 않는다
@Service
@Transactional(noRollbackFor = ApiException.class)
public class RefreshTokenService {

    public record Rotation(UUID userId, String refreshToken) {
    }

    private final RefreshTokenRepository tokens;
    private final AppProperties props;
    private final Clock clock;

    public RefreshTokenService(RefreshTokenRepository tokens, AppProperties props, Clock clock) {
        this.tokens = tokens;
        this.props = props;
        this.clock = clock;
    }

    public String issue(UUID userId) {
        String raw = TokenHasher.newToken();
        Instant now = clock.instant();
        tokens.save(new RefreshToken(userId, TokenHasher.sha256(raw), now.plus(props.jwt().refreshTtl()), now));
        return raw;
    }

    public Rotation rotate(String raw) {
        Instant now = clock.instant();
        RefreshToken token = tokens.findByTokenHash(TokenHasher.sha256(raw))
                .orElseThrow(() -> new ApiException(ErrorCode.INVALID_REFRESH_TOKEN));
        if (token.isRevoked()) {
            tokens.revokeAllForUser(token.getUserId(), now);
            throw new ApiException(ErrorCode.INVALID_REFRESH_TOKEN);
        }
        if (!now.isBefore(token.getExpiresAt())) {
            throw new ApiException(ErrorCode.INVALID_REFRESH_TOKEN);
        }
        if (tokens.revokeIfActive(token.getId(), now) == 0) {
            tokens.revokeAllForUser(token.getUserId(), now);
            throw new ApiException(ErrorCode.INVALID_REFRESH_TOKEN);
        }
        return new Rotation(token.getUserId(), issue(token.getUserId()));
    }

    public void revoke(String raw) {
        tokens.findByTokenHash(TokenHasher.sha256(raw))
                .filter(t -> !t.isRevoked())
                .ifPresent(t -> t.revoke(clock.instant()));
    }
}
