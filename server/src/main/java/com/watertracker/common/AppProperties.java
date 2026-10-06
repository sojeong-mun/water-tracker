package com.watertracker.common;

import java.time.Duration;
import java.util.List;
import org.springframework.boot.context.properties.ConfigurationProperties;

@ConfigurationProperties("app")
public record AppProperties(String publicBaseUrl, String mailFrom, Jwt jwt, Google google, Kakao kakao) {

    public record Jwt(String secret, Duration accessTtl, Duration refreshTtl) {
    }

    public record Google(List<String> clientIds) {
    }

    public record Kakao(long appId) {
    }
}
