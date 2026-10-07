package com.watertracker.stats;

import static org.assertj.core.api.Assertions.assertThat;

import com.watertracker.support.GroupTestSupport;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

class GroupStatsServiceTest extends GroupTestSupport {

    @Autowired
    private GroupStatsService stats;

    private static LocalDate d(String value) {
        return LocalDate.parse(value);
    }

    @Test
    void 기간_합계와_스냅샷과_현재_목표를_묶는다() {
        TestUser a = user("가", 2000);
        TestUser b = user("나", 500);
        insertLog(a.id(), "2026-10-05", 1500);
        insertLog(a.id(), "2026-10-05", 600);
        insertLog(a.id(), "2026-10-06", 300);
        insertLog(a.id(), "2026-09-01", 3000);
        insertSnapshot(a.id(), "2026-10-05", 2500);
        insertLog(b.id(), "2026-10-06", 1000);

        Map<UUID, MemberHistory> result = stats.load(List.of(a.id(), b.id()), d("2026-10-05"), d("2026-10-06"));

        assertThat(result.keySet()).containsExactly(a.id(), b.id());
        MemberHistory ha = result.get(a.id());
        assertThat(ha.nickname()).isEqualTo("가");
        assertThat(ha.total(d("2026-10-05"))).isEqualTo(2100);
        assertThat(ha.judgedGoal(d("2026-10-05"))).isEqualTo(2500);
        assertThat(ha.achieved(d("2026-10-05"))).isFalse();
        assertThat(ha.judgedGoal(d("2026-10-06"))).isEqualTo(2000);
        assertThat(ha.total(d("2026-09-01"))).isZero();
        MemberHistory hb = result.get(b.id());
        assertThat(hb.judgedGoal(d("2026-10-06"))).isEqualTo(1000);
        assertThat(hb.achieved(d("2026-10-06"))).isTrue();
    }

    @Test
    void 빈_목록이면_빈_결과() {
        assertThat(stats.load(List.of(), d("2026-10-05"), d("2026-10-06"))).isEmpty();
    }
}
