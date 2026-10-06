package com.watertracker.common;

public enum ErrorCode {
    VALIDATION_ERROR(400, "입력값을 확인해 주세요."),
    UNAUTHORIZED(401, "로그인이 필요합니다."),
    TOKEN_EXPIRED(401, "로그인이 만료되었습니다."),
    INVALID_CREDENTIALS(401, "이메일 또는 비밀번호가 올바르지 않습니다."),
    INVALID_REFRESH_TOKEN(401, "다시 로그인해 주세요."),
    INVALID_SOCIAL_TOKEN(401, "소셜 로그인 정보를 확인할 수 없습니다."),
    EMAIL_NOT_VERIFIED(403, "이메일 인증이 필요합니다."),
    NOT_FOUND(404, "대상을 찾을 수 없습니다."),
    EMAIL_ALREADY_EXISTS(409, "이미 가입된 이메일입니다."),
    TOO_MANY_REQUESTS(429, "요청이 너무 많습니다. 잠시 후 다시 시도해 주세요."),
    INTERNAL_ERROR(500, "일시적인 오류가 발생했습니다.");

    private final int status;
    private final String message;

    ErrorCode(int status, String message) {
        this.status = status;
        this.message = message;
    }

    public int status() {
        return status;
    }

    public String message() {
        return message;
    }
}
