package com.watertracker.auth;

import com.watertracker.auth.AuthDtos.TokenResponse;
import java.util.UUID;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.stereotype.Service;

@Service
public class SocialAuthService {

    private final UserIdentityRepository identities;
    private final AccountService accountService;
    private final TokenIssuer tokenIssuer;

    public SocialAuthService(UserIdentityRepository identities, AccountService accountService, TokenIssuer tokenIssuer) {
        this.identities = identities;
        this.accountService = accountService;
        this.tokenIssuer = tokenIssuer;
    }

    public TokenResponse login(SocialProfile profile) {
        UUID userId = identities.findByProviderAndProviderUserId(profile.provider(), profile.providerUserId())
                .map(UserIdentity::getUserId)
                .orElseGet(() -> createOrFindConcurrent(profile));
        return tokenIssuer.issueFor(userId);
    }

    // 같은 소셜 계정의 첫 로그인 요청이 동시에 두 번 오면 unique 제약에 걸린다. 그 경우 먼저 만든 쪽을 쓴다.
    private UUID createOrFindConcurrent(SocialProfile profile) {
        try {
            return accountService.createSocialUser(profile).getId();
        } catch (DataIntegrityViolationException e) {
            return identities.findByProviderAndProviderUserId(profile.provider(), profile.providerUserId())
                    .map(UserIdentity::getUserId)
                    .orElseThrow(() -> e);
        }
    }
}
