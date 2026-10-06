package com.watertracker;

import static org.assertj.core.api.Assertions.assertThat;

import com.watertracker.support.IntegrationTest;
import java.time.Clock;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

class WaterTrackerApplicationTests extends IntegrationTest {

    @Autowired
    Clock injectedClock;

    @Test
    void contextLoadsWithTestClock() {
        assertThat(injectedClock.instant()).isEqualTo(com.watertracker.support.MutableClock.DEFAULT);
    }
}
