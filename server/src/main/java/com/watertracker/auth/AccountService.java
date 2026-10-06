package com.watertracker.auth;

import com.watertracker.badge.BadgeSeeder;
import com.watertracker.common.ApiException;
import com.watertracker.common.ErrorCode;
import com.watertracker.profile.Profile;
import com.watertracker.profile.ProfileRepository;
import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.time.Clock;
import java.util.Locale;
import java.util.UUID;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class AccountService {

    static final int BCRYPT_MAX_BYTES = 72;
    private static final int MAX_NICKNAME_LENGTH = 12;
    private static final String FALLBACK_NICKNAME = "사용자";

    private final UserRepository users;
    private final UserIdentityRepository identities;
    private final ProfileRepository profiles;
    private final BadgeSeeder badgeSeeder;
    private final PasswordEncoder passwordEncoder;
    private final Clock clock;

    public AccountService(UserRepository users, UserIdentityRepository identities, ProfileRepository profiles,
            BadgeSeeder badgeSeeder, PasswordEncoder passwordEncoder, Clock clock) {
        this.users = users;
        this.identities = identities;
        this.profiles = profiles;
        this.badgeSeeder = badgeSeeder;
        this.passwordEncoder = passwordEncoder;
        this.clock = clock;
    }

    public static String normalizeEmail(String email) {
        return email.trim().toLowerCase(Locale.ROOT);
    }

    @Transactional
    public User createEmailUser(String email, String rawPassword, String nickname, BigDecimal weightKg,
            boolean marketingConsent) {
        if (rawPassword.getBytes(StandardCharsets.UTF_8).length > BCRYPT_MAX_BYTES) {
            throw new ApiException(ErrorCode.VALIDATION_ERROR);
        }
        String normalized = normalizeEmail(email);
        if (users.existsByEmail(normalized)) {
            throw new ApiException(ErrorCode.EMAIL_ALREADY_EXISTS);
        }
        User user;
        try {
            user = users.saveAndFlush(User.emailUser(
                    normalized, passwordEncoder.encode(rawPassword), marketingConsent, clock.instant()));
        } catch (DataIntegrityViolationException e) {
            // existsByEmail 확인과 저장 사이에 같은 이메일 가입이 끼어든 경우
            throw new ApiException(ErrorCode.EMAIL_ALREADY_EXISTS);
        }
        initializeUserData(user.getId(), nickname.trim(), weightKg);
        return user;
    }

    public static String socialNickname(String raw) {
        String trimmed = raw == null ? "" : raw.trim();
        if (trimmed.isEmpty()) {
            return FALLBACK_NICKNAME;
        }
        return trimmed.length() > MAX_NICKNAME_LENGTH ? trimmed.substring(0, MAX_NICKNAME_LENGTH) : trimmed;
    }

    @Transactional
    public User createSocialUser(SocialProfile profile) {
        User user = users.saveAndFlush(User.socialUser(clock.instant()));
        identities.saveAndFlush(new UserIdentity(
                user.getId(), profile.provider(), profile.providerUserId(), profile.email(), clock.instant()));
        initializeUserData(user.getId(), socialNickname(profile.nickname()), null);
        return user;
    }

    void initializeUserData(UUID userId, String nickname, BigDecimal weightKg) {
        profiles.saveAndFlush(Profile.create(userId, nickname, weightKg, clock.instant()));
        badgeSeeder.seedFor(userId);
    }
}
