package com.watertracker.auth;

public record SocialProfile(String provider, String providerUserId, String email, String nickname) {
}
