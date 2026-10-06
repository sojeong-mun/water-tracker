package com.watertracker.common;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.concurrent.ConcurrentHashMap;
import org.springframework.stereotype.Component;

/** 단일 서버 인메모리 고정 윈도 제한. 재시작 시 초기화되는 것은 허용한다(스펙 8장). */
@Component
public class RateLimiter {

    private static final int CLEANUP_THRESHOLD = 10_000;

    private record Window(Instant start, Duration length, int count) {
        boolean expired(Instant now) {
            return !now.isBefore(start.plus(length));
        }
    }

    private final Clock clock;
    private final ConcurrentHashMap<String, Window> windows = new ConcurrentHashMap<>();

    public RateLimiter(Clock clock) {
        this.clock = clock;
    }

    public void check(String key, int limit, Duration window) {
        Instant now = clock.instant();
        if (windows.size() > CLEANUP_THRESHOLD) {
            windows.values().removeIf(w -> w.expired(now));
        }
        Window current = windows.compute(key, (k, w) -> w == null || w.expired(now)
                ? new Window(now, window, 1)
                : new Window(w.start(), w.length(), w.count() + 1));
        if (current.count() > limit) {
            throw new ApiException(ErrorCode.TOO_MANY_REQUESTS);
        }
    }

    public void reset() {
        windows.clear();
    }
}
