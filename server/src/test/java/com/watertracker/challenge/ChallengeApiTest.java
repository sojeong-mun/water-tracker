package com.watertracker.challenge;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import com.watertracker.support.GroupTestSupport;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;

class ChallengeApiTest extends GroupTestSupport {

    private TestUser owner;
    private TestUser member;
    private CreatedGroup group;

    @BeforeEach
    void setUp() throws Exception {
        owner = user("방장");
        member = user("멤버");
        group = createGroup(owner, "물친구");
        join(member, group.inviteCode());
    }

    private static String body(String title, String start, String end, int target) {
        return "{\"title\":\"" + title + "\",\"betText\":\" 진 사람 커피 \",\"startDate\":\"" + start
                + "\",\"endDate\":\"" + end + "\",\"targetDays\":" + target + "}";
    }

    private ResultActions create(TestUser user, String json) throws Exception {
        return mvc.perform(post("/api/v1/groups/" + group.id() + "/challenges").header("Authorization", bearer(user))
                .contentType(MediaType.APPLICATION_JSON).content(json));
    }

    private UUID createDefault() throws Exception {
        String res = create(owner, body("7일 챌린지", "2026-10-07", "2026-10-13", 5))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        return UUID.fromString(JsonPath.read(res, "$.id"));
    }

    private ResultActions participate(TestUser user, UUID challengeId) throws Exception {
        return mvc.perform(post("/api/v1/challenges/" + challengeId + "/participants/me")
                .header("Authorization", bearer(user)));
    }

    private ResultActions detail(TestUser user, UUID challengeId) throws Exception {
        return mvc.perform(get("/api/v1/challenges/" + challengeId).header("Authorization", bearer(user)));
    }

    private void setToday(String kstDate) {
        setNow(Instant.parse(kstDate + "T03:00:00Z"));
    }

    /** JWT 만료 검사가 테스트 시계를 쓰므로 시계를 옮긴 뒤 토큰을 다시 발급한다. */
    private void setNow(Instant now) {
        clock.set(now);
        owner = new TestUser(owner.id(), jwtService.issueAccessToken(owner.id()));
        member = new TestUser(member.id(), jwtService.issueAccessToken(member.id()));
    }

    @Test
    void 방장이_만들면_예정_상태로_보인다() throws Exception {
        create(owner, body(" 7일 챌린지 ", "2026-10-07", "2026-10-13", 5))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.title").value("7일 챌린지"))
                .andExpect(jsonPath("$.betText").value("진 사람 커피"))
                .andExpect(jsonPath("$.status").value("upcoming"))
                .andExpect(jsonPath("$.participantCount").value(0))
                .andExpect(jsonPath("$.joined").value(false));

        mvc.perform(get("/api/v1/groups/" + group.id() + "/challenges").header("Authorization", bearer(member)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(1));
    }

    @Test
    void 멤버는_만들_수_없다() throws Exception {
        create(member, body("7일", "2026-10-07", "2026-10-13", 5))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value("NOT_GROUP_OWNER"));
    }

    @Test
    void 입력_검증() throws Exception {
        create(owner, body("오늘시작", "2026-10-06", "2026-10-12", 3)).andExpect(status().isBadRequest());
        create(owner, body("32일", "2026-10-07", "2026-11-07", 3)).andExpect(status().isBadRequest());
        create(owner, body("목표초과", "2026-10-07", "2026-10-09", 4)).andExpect(status().isBadRequest());
        create(owner, body("역순", "2026-10-09", "2026-10-07", 1)).andExpect(status().isBadRequest());
        create(owner, body("   ", "2026-10-07", "2026-10-09", 1)).andExpect(status().isBadRequest());
        create(owner, body("날짜", "2026/10/07", "2026-10-09", 1)).andExpect(status().isBadRequest());
    }

    @Test
    void 진행_중이거나_예정인_챌린지가_있으면_409() throws Exception {
        createDefault();

        create(owner, body("또", "2026-10-20", "2026-10-21", 1))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("ACTIVE_CHALLENGE_EXISTS"));
    }

    @Test
    void 끝난_챌린지만_있으면_새로_만들_수_있다() throws Exception {
        createDefault();
        setToday("2026-10-14");

        create(owner, body("2회차", "2026-10-15", "2026-10-21", 3)).andExpect(status().isCreated());
    }

    @Test
    void 시작_전에만_참여하고_취소한다() throws Exception {
        UUID id = createDefault();

        participate(member, id).andExpect(status().isNoContent());
        participate(member, id).andExpect(status().isNoContent());
        detail(member, id)
                .andExpect(jsonPath("$.joined").value(true))
                .andExpect(jsonPath("$.participants.length()").value(1));
        mvc.perform(delete("/api/v1/challenges/" + id + "/participants/me").header("Authorization", bearer(member)))
                .andExpect(status().isNoContent());
        detail(member, id).andExpect(jsonPath("$.joined").value(false));

        setToday("2026-10-07");
        participate(member, id)
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("CHALLENGE_NOT_JOINABLE"));
    }

    @Test
    void 끝나면_달성_일수로_성공과_순위를_준다() throws Exception {
        UUID id = createDefault();
        participate(owner, id);
        participate(member, id);
        for (String day : new String[] {"2026-10-07", "2026-10-08", "2026-10-09", "2026-10-10", "2026-10-11"}) {
            insertLog(member.id(), day, 2000);
        }
        insertLog(owner.id(), "2026-10-07", 2000);
        insertLog(member.id(), "2026-10-14", 2000);
        setToday("2026-10-14");

        detail(owner, id)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("ended"))
                .andExpect(jsonPath("$.owner").value(true))
                .andExpect(jsonPath("$.participants[0].nickname").value("멤버"))
                .andExpect(jsonPath("$.participants[0].rank").value(1))
                .andExpect(jsonPath("$.participants[0].achievedDays").value(5))
                .andExpect(jsonPath("$.participants[0].success").value(true))
                .andExpect(jsonPath("$.participants[1].achievedDays").value(1))
                .andExpect(jsonPath("$.participants[1].success").value(false))
                .andExpect(jsonPath("$.participants[1].me").value(true));
    }

    @Test
    void 목록에_참여한_시작된_챌린지의_내_달성_일수를_준다() throws Exception {
        UUID id = createDefault();
        participate(member, id);
        String listUrl = "/api/v1/groups/" + group.id() + "/challenges";

        mvc.perform(get(listUrl).header("Authorization", bearer(member)))
                .andExpect(jsonPath("$[0].myAchievedDays").doesNotExist());

        insertLog(member.id(), "2026-10-07", 2000);
        insertLog(member.id(), "2026-10-08", 2000);
        setToday("2026-10-08");

        mvc.perform(get(listUrl).header("Authorization", bearer(member)))
                .andExpect(jsonPath("$[0].status").value("active"))
                .andExpect(jsonPath("$[0].myAchievedDays").value(2));
        mvc.perform(get(listUrl).header("Authorization", bearer(owner)))
                .andExpect(jsonPath("$[0].myAchievedDays").doesNotExist());
    }

    @Test
    void 삭제는_방장이_예정_상태에서만() throws Exception {
        UUID id = createDefault();
        mvc.perform(delete("/api/v1/challenges/" + id).header("Authorization", bearer(member)))
                .andExpect(status().isForbidden());

        setToday("2026-10-07");
        mvc.perform(delete("/api/v1/challenges/" + id).header("Authorization", bearer(owner)))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("CHALLENGE_NOT_JOINABLE"));

        setToday("2026-10-06");
        mvc.perform(delete("/api/v1/challenges/" + id).header("Authorization", bearer(owner)))
                .andExpect(status().isNoContent());
    }

    @Test
    void 비멤버는_볼_수_없다() throws Exception {
        UUID id = createDefault();
        TestUser stranger = user("남");

        detail(stranger, id).andExpect(status().isNotFound());
        participate(stranger, id).andExpect(status().isNotFound());
        mvc.perform(get("/api/v1/groups/" + group.id() + "/challenges").header("Authorization", bearer(stranger)))
                .andExpect(status().isNotFound());
    }

    @Test
    void 날짜_검증은_KST_기준이다() throws Exception {
        setNow(Instant.parse("2026-10-06T15:30:00Z"));

        create(owner, body("자정넘김", "2026-10-07", "2026-10-08", 1)).andExpect(status().isBadRequest());
        create(owner, body("내일", "2026-10-08", "2026-10-09", 1)).andExpect(status().isCreated());
    }
}
