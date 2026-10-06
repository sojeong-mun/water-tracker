package com.watertracker.auth;

import com.watertracker.auth.AuthDtos.LoginRequest;
import com.watertracker.auth.AuthDtos.RefreshRequest;
import com.watertracker.auth.AuthDtos.ResendRequest;
import com.watertracker.auth.AuthDtos.SignupRequest;
import com.watertracker.auth.AuthDtos.TokenResponse;
import jakarta.validation.Valid;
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

    private final AccountService accountService;
    private final EmailVerificationService emailVerificationService;
    private final PasswordAuthService passwordAuthService;
    private final TokenIssuer tokenIssuer;
    private final RefreshTokenService refreshTokenService;

    public AuthController(AccountService accountService, EmailVerificationService emailVerificationService,
            PasswordAuthService passwordAuthService, TokenIssuer tokenIssuer, RefreshTokenService refreshTokenService) {
        this.accountService = accountService;
        this.emailVerificationService = emailVerificationService;
        this.passwordAuthService = passwordAuthService;
        this.tokenIssuer = tokenIssuer;
        this.refreshTokenService = refreshTokenService;
    }

    @PostMapping("/signup")
    public ResponseEntity<Void> signup(@Valid @RequestBody SignupRequest request) {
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
    public ResponseEntity<Void> resend(@Valid @RequestBody ResendRequest request) {
        emailVerificationService.resend(request.email());
        return ResponseEntity.noContent().build();
    }

    @PostMapping("/login")
    public TokenResponse login(@Valid @RequestBody LoginRequest request) {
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
}
