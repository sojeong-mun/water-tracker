package com.watertracker.support;

import java.sql.Timestamp;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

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
}
