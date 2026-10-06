package com.watertracker.auth;

public interface VerificationMailer {

    void sendVerification(String to, String verifyLink);
}
