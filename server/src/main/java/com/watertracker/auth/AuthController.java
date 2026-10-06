package com.watertracker.auth;

import com.watertracker.auth.AuthDtos.ResendRequest;
import com.watertracker.auth.AuthDtos.SignupRequest;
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

    public AuthController(AccountService accountService, EmailVerificationService emailVerificationService) {
        this.accountService = accountService;
        this.emailVerificationService = emailVerificationService;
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
}
