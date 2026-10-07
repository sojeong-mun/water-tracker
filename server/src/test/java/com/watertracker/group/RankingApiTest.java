package com.watertracker.group;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.watertracker.support.GroupTestSupport;
import java.time.Instant;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.test.web.servlet.ResultActions;

class RankingApiTest extends GroupTestSupport {

    private TestUser a;
    private TestUser b;
    private TestUser c;
    private CreatedGroup group;

    @BeforeEach
    void setUp() throws Exception {
        a = user("가");
        b = user("나");
        c = user("다");
        group = createGroup(a, "물친구");
        join(b, group.inviteCode());
        join(c, group.inviteCode());
    }

    private ResultActions ranking(TestUser viewer, String week) throws Exception {
        var request = get("/api/v1/groups/" + group.id() + "/ranking").header("Authorization", bearer(viewer));
        return mvc.perform(week == null ? request : request.param("week", week));
    }

    @Test
    void 이번_주는_월요일부터_오늘까지_집계한다() throws Exception {
        insertLog(a.id(), "2026-10-05", 2000);
        insertLog(a.id(), "2026-10-06", 2000);
        insertLog(b.id(), "2026-10-05", 2000);
        insertLog(b.id(), "2026-10-06", 1000);
        insertLog(c.id(), "2026-10-04", 2000);

        ranking(b, null)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.weekStart").value("2026-10-05"))
                .andExpect(jsonPath("$.weekEnd").value("2026-10-11"))
                .andExpect(jsonPath("$.entries[0].nickname").value("가"))
                .andExpect(jsonPath("$.entries[0].rank").value(1))
                .andExpect(jsonPath("$.entries[0].achievedDays").value(2))
                .andExpect(jsonPath("$.entries[0].avgRatePercent").value(100))
                .andExpect(jsonPath("$.entries[1].nickname").value("나"))
                .andExpect(jsonPath("$.entries[1].avgRatePercent").value(75))
                .andExpect(jsonPath("$.entries[1].me").value(true))
                .andExpect(jsonPath("$.entries[2].nickname").value("다"))
                .andExpect(jsonPath("$.entries[2].achievedDays").value(0));
    }

    @Test
    void 지난_주는_7일로_나눈다() throws Exception {
        insertLog(c.id(), "2026-10-04", 2000);
        insertLog(c.id(), "2026-09-28", 2000);

        ranking(a, "last")
                .andExpect(jsonPath("$.weekStart").value("2026-09-28"))
                .andExpect(jsonPath("$.weekEnd").value("2026-10-04"))
                .andExpect(jsonPath("$.entries[0].nickname").value("다"))
                .andExpect(jsonPath("$.entries[0].achievedDays").value(2))
                .andExpect(jsonPath("$.entries[0].avgRatePercent").value(28))
                .andExpect(jsonPath("$.entries[1].rank").value(2))
                .andExpect(jsonPath("$.entries[2].rank").value(2));
    }

    @Test
    void 주_경계는_KST_월요일_0시다() throws Exception {
        clock.set(Instant.parse("2026-10-04T15:00:00Z"));
        ranking(reissue(a), null).andExpect(jsonPath("$.weekStart").value("2026-10-05"));

        clock.set(Instant.parse("2026-10-04T14:59:59Z"));
        ranking(reissue(a), null).andExpect(jsonPath("$.weekStart").value("2026-09-28"));
    }

    /** JWT 만료 검사가 테스트 시계를 쓰므로 시계를 옮긴 뒤 토큰을 다시 발급한다. */
    private TestUser reissue(TestUser user) {
        return new TestUser(user.id(), jwtService.issueAccessToken(user.id()));
    }

    @Test
    void 잘못된_week는_400_비멤버는_404() throws Exception {
        ranking(a, "next").andExpect(status().isBadRequest());
        ranking(user("남"), null).andExpect(status().isNotFound());
    }
}
