package com.watertracker.auth;

import com.watertracker.common.AppProperties;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.UUID;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.mail.MailException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

@Service
public class EmailVerificationService {

    private static final Logger log = LoggerFactory.getLogger(EmailVerificationService.class);
    private static final Duration TOKEN_TTL = Duration.ofHours(24);
    private static final Duration RESEND_INTERVAL = Duration.ofMinutes(1);

    private final EmailVerificationRepository verifications;
    private final UserRepository users;
    private final VerificationMailer mailer;
    private final AppProperties props;
    private final Clock clock;

    public EmailVerificationService(EmailVerificationRepository verifications, UserRepository users,
            VerificationMailer mailer, AppProperties props, Clock clock) {
        this.verifications = verifications;
        this.users = users;
        this.mailer = mailer;
        this.props = props;
        this.clock = clock;
    }

    /** 메일 발송 실패는 가입을 실패시키지 않는다. 사용자는 재발송으로 복구할 수 있다. */
    @Transactional
    public void sendVerification(User user) {
        String raw = TokenHasher.newToken();
        Instant now = clock.instant();
        verifications.save(new EmailVerification(user.getId(), TokenHasher.sha256(raw), now.plus(TOKEN_TTL), now));
        String link = props.publicBaseUrl() + "/api/v1/auth/verify?token=" + raw;
        String to = user.getEmail();
        UUID userId = user.getId();
        if (TransactionSynchronizationManager.isSynchronizationActive()) {
            TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
                @Override
                public void afterCommit() {
                    deliver(to, link, userId);
                }
            });
        } else {
            deliver(to, link, userId);
        }
    }

    private void deliver(String to, String link, UUID userId) {
        try {
            mailer.sendVerification(to, link);
        } catch (MailException e) {
            log.warn("인증 메일 발송 실패 userId={} cause={}", userId, e.getClass().getSimpleName());
        }
    }

    @Transactional
    public boolean verify(String rawToken) {
        Instant now = clock.instant();
        return verifications.findByTokenHash(TokenHasher.sha256(rawToken))
                .filter(v -> v.isUsable(now))
                .map(v -> {
                    v.markUsed(now);
                    users.findById(v.getUserId()).ifPresent(User::markEmailVerified);
                    return true;
                })
                .orElse(false);
    }

    /** 가입 여부를 드러내지 않도록 없는 이메일·이미 인증된 이메일·1분 내 재요청 모두 조용히 성공 처리한다. */
    @Transactional
    public void resend(String email) {
        User user = users.findByEmail(AccountService.normalizeEmail(email)).orElse(null);
        if (user == null || user.isEmailVerified()) {
            return;
        }
        Instant now = clock.instant();
        boolean tooSoon = verifications.findTopByUserIdOrderByCreatedAtDesc(user.getId())
                .filter(last -> last.getCreatedAt().plus(RESEND_INTERVAL).isAfter(now))
                .isPresent();
        if (tooSoon) {
            return;
        }
        sendVerification(user);
    }
}
