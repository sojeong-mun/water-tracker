package com.watertracker.auth;

import com.watertracker.auth.AuthDtos.TokenResponse;
import com.watertracker.common.ApiException;
import com.watertracker.common.ErrorCode;
import java.nio.charset.StandardCharsets;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

@Service
public class PasswordAuthService {

    private final UserRepository users;
    private final PasswordEncoder passwordEncoder;
    private final TokenIssuer tokenIssuer;

    public PasswordAuthService(UserRepository users, PasswordEncoder passwordEncoder, TokenIssuer tokenIssuer) {
        this.users = users;
        this.passwordEncoder = passwordEncoder;
        this.tokenIssuer = tokenIssuer;
    }

    public TokenResponse login(String email, String password) {
        // BCrypt 인코더는 72바이트 초과 입력에서 예외를 던질 수 있어 매칭 전에 차단한다
        if (password.getBytes(StandardCharsets.UTF_8).length > AccountService.BCRYPT_MAX_BYTES) {
            throw new ApiException(ErrorCode.INVALID_CREDENTIALS);
        }
        User user = users.findByEmail(AccountService.normalizeEmail(email))
                .filter(u -> u.getPasswordHash() != null && passwordEncoder.matches(password, u.getPasswordHash()))
                .orElseThrow(() -> new ApiException(ErrorCode.INVALID_CREDENTIALS));
        if (!user.isEmailVerified()) {
            throw new ApiException(ErrorCode.EMAIL_NOT_VERIFIED);
        }
        return tokenIssuer.issueFor(user.getId());
    }
}
