package com.watertracker.common;

import static org.assertj.core.api.Assertions.assertThatCode;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.watertracker.support.MutableClock;
import java.time.Duration;
import org.junit.jupiter.api.Test;

class RateLimiterTest {

    private final MutableClock clock = new MutableClock();
    private final RateLimiter limiter = new RateLimiter(clock);

    @Test
    void 한도까지는_허용하고_초과하면_429() {
        for (int i = 0; i < 3; i++) {
            limiter.check("k", 3, Duration.ofMinutes(1));
        }
        assertThatThrownBy(() -> limiter.check("k", 3, Duration.ofMinutes(1)))
                .isInstanceOf(ApiException.class)
                .extracting("code").isEqualTo(ErrorCode.TOO_MANY_REQUESTS);
    }

    @Test
    void 윈도가_지나면_다시_허용한다() {
        for (int i = 0; i < 3; i++) {
            limiter.check("k", 3, Duration.ofMinutes(1));
        }
        clock.advance(Duration.ofMinutes(1));
        assertThatCode(() -> limiter.check("k", 3, Duration.ofMinutes(1))).doesNotThrowAnyException();
    }

    @Test
    void 키가_다르면_따로_센다() {
        for (int i = 0; i < 3; i++) {
            limiter.check("a", 3, Duration.ofMinutes(1));
        }
        assertThatCode(() -> limiter.check("b", 3, Duration.ofMinutes(1))).doesNotThrowAnyException();
    }
}
