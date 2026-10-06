package com.watertracker.auth;

public interface GoogleTokenVerifier {

    SocialProfile verify(String idToken);
}
