package com.watertracker.auth;

public interface KakaoTokenVerifier {

    SocialProfile verify(String accessToken);
}
