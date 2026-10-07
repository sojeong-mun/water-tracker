package com.watertracker.group;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.watertracker.support.GroupTestSupport;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;

class GroupApiTest extends GroupTestSupport {

    private TestUser owner;
    private TestUser friend;

    @BeforeEach
    void setUp() {
        owner = user("방장");
        friend = user("친구", 500);
    }

    private ResultActions postGroup(TestUser user, String name) throws Exception {
        return mvc.perform(post("/api/v1/groups").header("Authorization", bearer(user))
                .contentType(MediaType.APPLICATION_JSON).content("{\"name\":\"" + name + "\"}"));
    }

    @Test
    void 그룹을_만들면_방장으로_참여하고_코드를_준다() throws Exception {
        postGroup(owner, "  물친구  ")
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.name").value("물친구"))
                .andExpect(jsonPath("$.owner").value(true))
                .andExpect(jsonPath("$.inviteCode").value(org.hamcrest.Matchers.matchesPattern(
                        "[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{8}")))
                .andExpect(jsonPath("$.date").value("2026-10-06"))
                .andExpect(jsonPath("$.members.length()").value(1))
                .andExpect(jsonPath("$.members[0].me").value(true))
                .andExpect(jsonPath("$.members[0].owner").value(true));
    }

    @Test
    void 이름은_trim_후_1에서_20자() throws Exception {
        postGroup(owner, "   ").andExpect(status().isBadRequest());
        postGroup(owner, "가".repeat(21)).andExpect(status().isBadRequest());
    }

    @Test
    void 소문자_코드로도_참여하고_현황판에_보인다() throws Exception {
        CreatedGroup group = createGroup(owner, "물친구");

        join(friend, group.inviteCode().toLowerCase())
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(group.id().toString()))
                .andExpect(jsonPath("$.owner").value(false))
                .andExpect(jsonPath("$.members.length()").value(2))
                .andExpect(jsonPath("$.members[1].nickname").value("친구"))
                .andExpect(jsonPath("$.members[1].me").value(true));
    }

    @Test
    void 잘못된_코드는_404() throws Exception {
        join(friend, "ZZZZZZZZ")
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value("INVALID_INVITE_CODE"));
    }

    @Test
    void 이미_참여했으면_409() throws Exception {
        CreatedGroup group = createGroup(owner, "물친구");

        join(owner, group.inviteCode())
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("ALREADY_GROUP_MEMBER"));
    }

    @Test
    void 열_명이면_더_참여할_수_없다() throws Exception {
        CreatedGroup group = createGroup(owner, "물친구");
        for (int i = 0; i < 9; i++) {
            insertMember(group.id(), user("멤버" + i).id(), "2026-10-06T00:00:00Z");
        }

        join(friend, group.inviteCode())
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("GROUP_FULL"));
    }

    @Test
    void 한_사람은_세_그룹까지() throws Exception {
        createGroup(owner, "하나");
        createGroup(owner, "둘");
        CreatedGroup third = createGroup(friend, "셋");
        join(owner, third.inviteCode()).andExpect(status().isOk());

        postGroup(owner, "넷")
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("GROUP_LIMIT_EXCEEDED"));
    }

    @Test
    void 세_그룹이면_참여도_막는다() throws Exception {
        createGroup(friend, "하나");
        createGroup(friend, "둘");
        createGroup(friend, "셋");
        CreatedGroup other = createGroup(owner, "넷");

        join(friend, other.inviteCode())
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("GROUP_LIMIT_EXCEEDED"));
    }

    @Test
    void 비멤버는_조회할_수_없다() throws Exception {
        CreatedGroup group = createGroup(owner, "물친구");

        mvc.perform(get("/api/v1/groups/" + group.id()).header("Authorization", bearer(friend)))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value("NOT_FOUND"));
    }

    @Test
    void 현황판은_그룹_판정_목표로_계산한다() throws Exception {
        CreatedGroup group = createGroup(owner, "물친구");
        join(friend, group.inviteCode());
        insertLog(friend.id(), "2026-10-05", 1200);
        insertLog(friend.id(), "2026-10-06", 1500);
        insertLog(owner.id(), "2026-10-06", 500);

        mvc.perform(get("/api/v1/groups/" + group.id()).header("Authorization", bearer(owner)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.members[0].totalMl").value(500))
                .andExpect(jsonPath("$.members[0].goalMl").value(2000))
                .andExpect(jsonPath("$.members[0].ratePercent").value(25))
                .andExpect(jsonPath("$.members[0].streak").value(0))
                .andExpect(jsonPath("$.members[1].totalMl").value(1500))
                .andExpect(jsonPath("$.members[1].goalMl").value(1000))
                .andExpect(jsonPath("$.members[1].ratePercent").value(100))
                .andExpect(jsonPath("$.members[1].streak").value(2))
                .andExpect(jsonPath("$.members[1].weightKg").doesNotExist());
    }

    @Test
    void 목록은_인원과_오늘_달성_인원을_준다() throws Exception {
        CreatedGroup group = createGroup(owner, "물친구");
        join(friend, group.inviteCode());
        insertLog(friend.id(), "2026-10-06", 1000);

        mvc.perform(get("/api/v1/groups").header("Authorization", bearer(owner)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(1))
                .andExpect(jsonPath("$[0].name").value("물친구"))
                .andExpect(jsonPath("$[0].memberCount").value(2))
                .andExpect(jsonPath("$[0].achievedTodayCount").value(1))
                .andExpect(jsonPath("$[0].owner").value(true));
    }

    @Test
    void 참여_시도는_1분에_10번까지() throws Exception {
        for (int i = 0; i < 10; i++) {
            join(friend, "ZZZZZZZZ").andExpect(status().isNotFound());
        }
        join(friend, "ZZZZZZZZ")
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.code").value("TOO_MANY_REQUESTS"));
    }
}
