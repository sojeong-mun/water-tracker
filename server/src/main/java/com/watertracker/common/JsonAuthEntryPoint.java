package com.watertracker.common;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import org.springframework.security.core.AuthenticationException;
import org.springframework.security.web.AuthenticationEntryPoint;
import org.springframework.stereotype.Component;

@Component
public class JsonAuthEntryPoint implements AuthenticationEntryPoint {

    @Override
    public void commence(HttpServletRequest request, HttpServletResponse response, AuthenticationException ex)
            throws IOException {
        // Nimbus 타임스탬프 검증 실패 메시지가 "Jwt expired at ..." 형태다. 앱이 refresh 시도 여부를 판단하는 근거.
        String message = ex.getMessage() == null ? "" : ex.getMessage();
        ErrorCode code = message.contains("expired") ? ErrorCode.TOKEN_EXPIRED : ErrorCode.UNAUTHORIZED;

        response.setStatus(code.status());
        response.setCharacterEncoding(StandardCharsets.UTF_8.name());
        response.setContentType("application/json");
        response.getWriter().write(
                "{\"code\":\"" + code.name() + "\",\"message\":\"" + code.message() + "\",\"fieldErrors\":null}");
    }
}
