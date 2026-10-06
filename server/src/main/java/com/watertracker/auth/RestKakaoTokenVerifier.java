package com.watertracker.auth;

import com.watertracker.common.ApiException;
import com.watertracker.common.AppProperties;
import com.watertracker.common.ErrorCode;
import java.time.Duration;
import java.util.Map;
import org.springframework.http.HttpHeaders;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

@Component
public class RestKakaoTokenVerifier implements KakaoTokenVerifier {

    private final RestClient client;
    private final AppProperties props;

    public RestKakaoTokenVerifier(AppProperties props) {
        SimpleClientHttpRequestFactory factory = new SimpleClientHttpRequestFactory();
        factory.setConnectTimeout(Duration.ofSeconds(5));
        factory.setReadTimeout(Duration.ofSeconds(5));
        this.client = RestClient.builder().baseUrl("https://kapi.kakao.com").requestFactory(factory).build();
        this.props = props;
    }

    @Override
    public SocialProfile verify(String accessToken) {
        try {
            Map<?, ?> info = get("/v1/user/access_token_info", accessToken);
            // 다른 카카오 앱에서 발급된 토큰 재사용 차단
            if (info == null || toLong(info.get("app_id")) != props.kakao().appId()) {
                throw new ApiException(ErrorCode.INVALID_SOCIAL_TOKEN);
            }
            Map<?, ?> me = get("/v2/user/me", accessToken);
            if (me == null || me.get("id") == null) {
                throw new ApiException(ErrorCode.INVALID_SOCIAL_TOKEN);
            }
            Map<?, ?> account = me.get("kakao_account") instanceof Map<?, ?> m ? m : Map.of();
            Map<?, ?> profile = account.get("profile") instanceof Map<?, ?> m ? m : Map.of();
            String email = Boolean.TRUE.equals(account.get("is_email_verified")) ? (String) account.get("email") : null;
            return new SocialProfile("kakao", String.valueOf(me.get("id")), email, (String) profile.get("nickname"));
        } catch (RestClientException | ClassCastException e) {
            throw new ApiException(ErrorCode.INVALID_SOCIAL_TOKEN);
        }
    }

    private Map<?, ?> get(String path, String accessToken) {
        return client.get()
                .uri(path)
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + accessToken)
                .retrieve()
                .body(Map.class);
    }

    private static long toLong(Object value) {
        return value instanceof Number n ? n.longValue() : -1L;
    }
}
