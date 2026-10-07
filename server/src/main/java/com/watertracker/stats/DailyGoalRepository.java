package com.watertracker.stats;

import java.time.LocalDate;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface DailyGoalRepository extends JpaRepository<DailyGoal, UUID> {

    List<DailyGoal> findByUserIdInAndLogDateBetween(Collection<UUID> userIds, LocalDate from, LocalDate to);

    @Modifying
    @Query(value = """
            insert into daily_goals (user_id, log_date, goal_ml) values (:userId, :date, :goalMl)
            on conflict (user_id, log_date) do nothing
            """, nativeQuery = true)
    int insertIfAbsent(@Param("userId") UUID userId, @Param("date") LocalDate date, @Param("goalMl") int goalMl);

    @Modifying
    @Query(value = """
            insert into daily_goals (user_id, log_date, goal_ml) values (:userId, :date, :goalMl)
            on conflict (user_id, log_date) do update set goal_ml = excluded.goal_ml
            """, nativeQuery = true)
    int upsert(@Param("userId") UUID userId, @Param("date") LocalDate date, @Param("goalMl") int goalMl);
}
