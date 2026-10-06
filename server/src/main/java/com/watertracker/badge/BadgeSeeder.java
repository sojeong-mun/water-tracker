package com.watertracker.badge;

import java.util.UUID;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;

/** 웹의 seed_badges_for_profile 트리거와 같은 SQL. 템플릿 추가 시 코드 수정 없이 신규 가입자에게 지급된다. */
@Component
public class BadgeSeeder {

    private final JdbcTemplate jdbc;

    public BadgeSeeder(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    public void seedFor(UUID userId) {
        jdbc.update("""
                insert into badges (user_id, label, description, condition_type, condition_value, sort_order)
                select ?, t.label, t.description, t.condition_type, t.condition_value, t.sort_order
                from badge_templates t
                on conflict (user_id, condition_type, condition_value) do nothing
                """, userId);
    }
}
