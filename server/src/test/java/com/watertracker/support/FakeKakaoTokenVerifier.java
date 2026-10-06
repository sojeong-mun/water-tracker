package com.watertracker.support;

import com.watertracker.auth.KakaoTokenVerifier;
import com.watertracker.auth.SocialProfile;
import com.watertracker.common.ApiException;
import com.watertracker.common.ErrorCode;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

public class FakeKakaoTokenVerifier implements KakaoTokenVerifier {

    private final Map<String, SocialProfile> tokens = new ConcurrentHashMap<>();

    public void register(String token, SocialProfile profile) {
        tokens.put(token, profile);
    }

    public void clear() {
        tokens.clear();
    }

    @Override
    public SocialProfile verify(String accessToken) {
        SocialProfile profile = tokens.get(accessToken);
        if (profile == null) {
            throw new ApiException(ErrorCode.INVALID_SOCIAL_TOKEN);
        }
        return profile;
    }
}
