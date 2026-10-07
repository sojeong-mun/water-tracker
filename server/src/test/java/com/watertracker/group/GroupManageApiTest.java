package com.watertracker.group;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import com.watertracker.support.GroupTestSupport;
import java.time.Duration;
import java.time.LocalDate;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

class GroupManageApiTest extends GroupTestSupport {

    private TestUser owner;
    private TestUser first;
    private TestUser second;
    private CreatedGroup group;

    @BeforeEach
    void setUp() throws Exception {
        owner = user("방장");
        first = user("첫째");
        second = user("둘째");
        group = createGroup(owner, "물친구");
        clock.advance(Duration.ofMinutes(1));
        join(first, group.inviteCode());
        clock.advance(Duration.ofMinutes(1));
        join(second, group.inviteCode());
    }

    private String url(String suffix) {
        return "/api/v1/groups/" + group.id() + suffix;
    }

    private UUID insertChallengeWithParticipant(UUID userId) {
        UUID challengeId = UUID.randomUUID();
        jdbc.update("""
                insert into challenges (id, group_id, creator_id, title, start_date, end_date, target_days)
                values (?, ?, ?, '7일', ?, ?, 3)
                """, challengeId, group.id(), owner.id(), LocalDate.parse("2026-10-07"), LocalDate.parse("2026-10-13"));
        jdbc.update("insert into challenge_participants (challenge_id, user_id) values (?, ?)", challengeId, userId);
        return challengeId;
    }

    private int participantCount(UUID challengeId) {
        return jdbc.queryForObject("select count(*) from challenge_participants where challenge_id = ?",
                Integer.class, challengeId);
    }

    @Test
    void 방장은_이름을_바꾼다() throws Exception {
        mvc.perform(patch(url("")).header("Authorization", bearer(owner))
                        .contentType(MediaType.APPLICATION_JSON).content("{\"name\":\" 새이름 \"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.name").value("새이름"));
    }

    @Test
    void 멤버는_이름을_못_바꾸고_비멤버는_404() throws Exception {
        mvc.perform(patch(url("")).header("Authorization", bearer(first))
                        .contentType(MediaType.APPLICATION_JSON).content("{\"name\":\"새이름\"}"))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value("NOT_GROUP_OWNER"));
        mvc.perform(patch(url("")).header("Authorization", bearer(user("남")))
                        .contentType(MediaType.APPLICATION_JSON).content("{\"name\":\"새이름\"}"))
                .andExpect(status().isNotFound());
    }

    @Test
    void 코드를_재발급하면_예전_코드는_못_쓴다() throws Exception {
        String body = mvc.perform(post(url("/invite-code")).header("Authorization", bearer(owner)))
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();
        String newCode = JsonPath.read(body, "$.inviteCode");

        assertThat(newCode).isNotEqualTo(group.inviteCode());
        join(user("새친구"), group.inviteCode())
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value("INVALID_INVITE_CODE"));
        join(user("새친구2"), newCode).andExpect(status().isOk());
    }

    @Test
    void 멤버가_나가면_챌린지_참여도_사라진다() throws Exception {
        UUID challengeId = insertChallengeWithParticipant(first.id());

        mvc.perform(delete(url("/members/me")).header("Authorization", bearer(first)))
                .andExpect(status().isNoContent());

        assertThat(participantCount(challengeId)).isZero();
        mvc.perform(get(url("")).header("Authorization", bearer(first)))
                .andExpect(status().isNotFound());
    }

    @Test
    void 방장이_나가면_가장_먼저_들어온_멤버가_방장이_된다() throws Exception {
        mvc.perform(delete(url("/members/me")).header("Authorization", bearer(owner)))
                .andExpect(status().isNoContent());

        mvc.perform(get(url("")).header("Authorization", bearer(first)))
                .andExpect(jsonPath("$.owner").value(true))
                .andExpect(jsonPath("$.members.length()").value(2));
    }

    @Test
    void 마지막_사람이_나가면_그룹이_사라진다() throws Exception {
        mvc.perform(delete(url("/members/me")).header("Authorization", bearer(second)));
        mvc.perform(delete(url("/members/me")).header("Authorization", bearer(first)));
        mvc.perform(delete(url("/members/me")).header("Authorization", bearer(owner)))
                .andExpect(status().isNoContent());

        Integer count = jdbc.queryForObject("select count(*) from friend_groups", Integer.class);
        assertThat(count).isZero();
    }

    @Test
    void 방장은_멤버를_내보낸다() throws Exception {
        UUID challengeId = insertChallengeWithParticipant(second.id());

        mvc.perform(delete(url("/members/" + second.id())).header("Authorization", bearer(owner)))
                .andExpect(status().isNoContent());

        assertThat(participantCount(challengeId)).isZero();
        mvc.perform(get(url("")).header("Authorization", bearer(owner)))
                .andExpect(jsonPath("$.members.length()").value(2));
    }

    @Test
    void 강퇴_권한과_대상_검증() throws Exception {
        mvc.perform(delete(url("/members/" + second.id())).header("Authorization", bearer(first)))
                .andExpect(status().isForbidden());
        mvc.perform(delete(url("/members/" + owner.id())).header("Authorization", bearer(owner)))
                .andExpect(status().isBadRequest());
        mvc.perform(delete(url("/members/" + user("남").id())).header("Authorization", bearer(owner)))
                .andExpect(status().isNotFound());
    }

    @Test
    void 방장은_그룹을_삭제한다() throws Exception {
        mvc.perform(delete(url("")).header("Authorization", bearer(first)))
                .andExpect(status().isForbidden());

        mvc.perform(delete(url("")).header("Authorization", bearer(owner)))
                .andExpect(status().isNoContent());

        mvc.perform(get(url("")).header("Authorization", bearer(owner)))
                .andExpect(status().isNotFound());
        Integer members = jdbc.queryForObject("select count(*) from group_members", Integer.class);
        assertThat(members).isZero();
    }
}
