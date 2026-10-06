package com.watertracker.auth;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.math.BigDecimal;

public final class AuthDtos {

    private AuthDtos() {
    }

    // BCrypt는 72바이트까지만 사용하므로 비밀번호 상한을 72로 둔다
    public record SignupRequest(
            @NotBlank @Email @Size(max = 254) String email,
            @NotBlank @Size(min = 8, max = 72) String password,
            @NotBlank @Size(max = 12) String nickname,
            @DecimalMin(value = "0", inclusive = false) @DecimalMax("500") BigDecimal weightKg,
            boolean marketingConsent) {
    }

    public record ResendRequest(@NotBlank @Email String email) {
    }

    public record LoginRequest(@NotBlank @Email String email, @NotBlank String password) {
    }

    public record RefreshRequest(@NotBlank String refreshToken) {
    }

    public record GoogleLoginRequest(@NotBlank String idToken) {
    }

    public record KakaoLoginRequest(@NotBlank String accessToken) {
    }

    public record TokenResponse(String accessToken, String refreshToken) {
    }
}
