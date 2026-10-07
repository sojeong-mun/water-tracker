package com.watertracker.support;

import com.jayway.jsonpath.JsonPath;
import java.sql.Timestamp;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** 가입 API(bcrypt)를 거치지 않고 사용자·프로필을 바로 넣어 그룹 테스트를 빠르게 한다. 배지는 만들지 않는다. */
public abstract class GroupTestSupport extends IntegrationTest {

    protected TestUser user(String nickname) {
        return user(nickname, 2000);
    }

    protected TestUser user(String nickname, int goalMl) {
        UUID id = UUID.randomUUID();
        jdbc.update("insert into users (id, email, email_verified) values (?, ?, true)", id, id + "@test.com");
        jdbc.update("insert into profiles (user_id, nickname, daily_goal_ml) values (?, ?, ?)", id, nickname, goalMl);
        return new TestUser(id, jwtService.issueAccessToken(id));
    }

    protected void insertLog(UUID userId, String date, int effectiveMl) {
        jdbc.update("""
                insert into drink_logs (user_id, logged_at, category_id, amount_ml, effective_ml, log_date)
                values (?, now(), 'water', ?, ?, ?)
                """, userId, effectiveMl, effectiveMl, LocalDate.parse(date));
    }

    protected void insertSnapshot(UUID userId, String date, int goalMl) {
        jdbc.update("insert into daily_goals (user_id, log_date, goal_ml) values (?, ?, ?)",
                userId, LocalDate.parse(date), goalMl);
    }

    protected void insertMember(UUID groupId, UUID userId, String joinedAtIso) {
        jdbc.update("insert into group_members (group_id, user_id, joined_at) values (?, ?, ?)",
                groupId, userId, Timestamp.from(Instant.parse(joinedAtIso)));
    }

    protected record CreatedGroup(UUID id, String inviteCode) {
    }

    protected CreatedGroup createGroup(TestUser owner, String name) throws Exception {
        String body = mvc.perform(post("/api/v1/groups").header("Authorization", bearer(owner))
                        .contentType(MediaType.APPLICATION_JSON).content("{\"name\":\"" + name + "\"}"))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        return new CreatedGroup(UUID.fromString(JsonPath.read(body, "$.id")), JsonPath.read(body, "$.inviteCode"));
    }

    /** MutableClock이 고정이라 가입 시각이 같아지면 멤버 순서가 비결정적이 된다. 참여마다 1초씩 진행한다. */
    protected ResultActions join(TestUser user, String code) throws Exception {
        clock.advance(Duration.ofSeconds(1));
        return mvc.perform(post("/api/v1/groups/join").header("Authorization", bearer(user))
                .contentType(MediaType.APPLICATION_JSON).content("{\"inviteCode\":\"" + code + "\"}"));
    }
}
