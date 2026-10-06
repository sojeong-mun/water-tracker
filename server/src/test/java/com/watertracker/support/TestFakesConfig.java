package com.watertracker.support;

import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Primary;

@TestConfiguration(proxyBeanMethods = false)
public class TestFakesConfig {

    @Bean
    @Primary
    MutableClock testClock() {
        return new MutableClock();
    }

    @Bean
    @Primary
    FakeVerificationMailer fakeVerificationMailer() {
        return new FakeVerificationMailer();
    }

    @Bean
    @Primary
    FakeGoogleTokenVerifier fakeGoogleTokenVerifier() {
        return new FakeGoogleTokenVerifier();
    }

    @Bean
    @Primary
    FakeKakaoTokenVerifier fakeKakaoTokenVerifier() {
        return new FakeKakaoTokenVerifier();
    }
}
