package com.watertracker.auth;

import com.watertracker.auth.AuthDtos.GoogleLoginRequest;
import com.watertracker.auth.AuthDtos.KakaoLoginRequest;
import com.watertracker.auth.AuthDtos.LoginRequest;
import com.watertracker.auth.AuthDtos.RefreshRequest;
import com.watertracker.auth.AuthDtos.ResendRequest;
import com.watertracker.auth.AuthDtos.SignupRequest;
import com.watertracker.auth.AuthDtos.TokenResponse;
import com.watertracker.common.RateLimiter;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import java.time.Duration;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/auth")
public class AuthController {

    private static final Duration SIGNUP_WINDOW = Duration.ofMinutes(10);
    private static final int SIGNUP_LIMIT = 5;
    private static final Duration LOGIN_WINDOW = Duration.ofMinutes(5);
    private static final int LOGIN_LIMIT = 10;
    private static final int LOGIN_IP_LIMIT = 50;
    private static final Duration RESEND_WINDOW = Duration.ofMinutes(10);
    private static final int RESEND_LIMIT = 5;
    private static final Duration SOCIAL_WINDOW = Duration.ofMinutes(5);
    private static final int SOCIAL_LIMIT = 20;

    private final AccountService accountService;
    private final EmailVerificationService emailVerificationService;
    private final PasswordAuthService passwordAuthService;
    private final TokenIssuer tokenIssuer;
    private final RefreshTokenService refreshTokenService;
    private final SocialAuthService socialAuthService;
    private final GoogleTokenVerifier googleTokenVerifier;
    private final KakaoTokenVerifier kakaoTokenVerifier;
    private final RateLimiter rateLimiter;

    public AuthController(AccountService accountService, EmailVerificationService emailVerificationService,
            PasswordAuthService passwordAuthService, TokenIssuer tokenIssuer, RefreshTokenService refreshTokenService,
            SocialAuthService socialAuthService, GoogleTokenVerifier googleTokenVerifier,
            KakaoTokenVerifier kakaoTokenVerifier, RateLimiter rateLimiter) {
        this.rateLimiter = rateLimiter;
        this.socialAuthService = socialAuthService;
        this.googleTokenVerifier = googleTokenVerifier;
        this.kakaoTokenVerifier = kakaoTokenVerifier;
        this.accountService = accountService;
        this.emailVerificationService = emailVerificationService;
        this.passwordAuthService = passwordAuthService;
        this.tokenIssuer = tokenIssuer;
        this.refreshTokenService = refreshTokenService;
    }

    @PostMapping("/signup")
    public ResponseEntity<Void> signup(@Valid @RequestBody SignupRequest request, HttpServletRequest http) {
        rateLimiter.check("signup:" + http.getRemoteAddr(), SIGNUP_LIMIT, SIGNUP_WINDOW);
        User user = accountService.createEmailUser(
                request.email(), request.password(), request.nickname(), request.weightKg(), request.marketingConsent());
        emailVerificationService.sendVerification(user);
        return ResponseEntity.status(HttpStatus.CREATED).build();
    }

    @GetMapping(value = "/verify", produces = "text/html;charset=UTF-8")
    public String verify(@RequestParam String token) {
        return VerifyPage.render(emailVerificationService.verify(token));
    }

    @PostMapping("/resend-verification")
    public ResponseEntity<Void> resend(@Valid @RequestBody ResendRequest request, HttpServletRequest http) {
        rateLimiter.check("resend:" + http.getRemoteAddr(), RESEND_LIMIT, RESEND_WINDOW);
        emailVerificationService.resend(request.email());
        return ResponseEntity.noContent().build();
    }

    @PostMapping("/login")
    public TokenResponse login(@Valid @RequestBody LoginRequest request, HttpServletRequest http) {
        rateLimiter.check("login-ip:" + http.getRemoteAddr(), LOGIN_IP_LIMIT, LOGIN_WINDOW);
        String key = "login:" + http.getRemoteAddr() + ":" + AccountService.normalizeEmail(request.email());
        rateLimiter.check(key, LOGIN_LIMIT, LOGIN_WINDOW);
        return passwordAuthService.login(request.email(), request.password());
    }

    @PostMapping("/refresh")
    public TokenResponse refresh(@Valid @RequestBody RefreshRequest request) {
        return tokenIssuer.refresh(request.refreshToken());
    }

    @PostMapping("/logout")
    public ResponseEntity<Void> logout(@Valid @RequestBody RefreshRequest request) {
        refreshTokenService.revoke(request.refreshToken());
        return ResponseEntity.noContent().build();
    }

    @PostMapping("/social/google")
    public TokenResponse google(@Valid @RequestBody GoogleLoginRequest request, HttpServletRequest http) {
        rateLimiter.check("social:" + http.getRemoteAddr(), SOCIAL_LIMIT, SOCIAL_WINDOW);
        return socialAuthService.login(googleTokenVerifier.verify(request.idToken()));
    }

    @PostMapping("/social/kakao")
    public TokenResponse kakao(@Valid @RequestBody KakaoLoginRequest request, HttpServletRequest http) {
        rateLimiter.check("social:" + http.getRemoteAddr(), SOCIAL_LIMIT, SOCIAL_WINDOW);
        return socialAuthService.login(kakaoTokenVerifier.verify(request.accessToken()));
    }
}
