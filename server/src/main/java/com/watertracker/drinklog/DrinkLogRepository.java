package com.watertracker.drinklog;

import com.watertracker.stats.DailyTotal;
import com.watertracker.stats.UserDailyTotal;
import java.time.LocalDate;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface DrinkLogRepository extends JpaRepository<DrinkLog, UUID> {

    List<DrinkLog> findByUserIdAndLogDateOrderByLoggedAtAsc(UUID userId, LocalDate logDate);

    List<DrinkLog> findByUserIdAndLogDateBetweenOrderByLoggedAtAsc(UUID userId, LocalDate from, LocalDate to);

    Optional<DrinkLog> findByIdAndUserId(UUID id, UUID userId);

    long countByUserId(UUID userId);

    @Query("select new com.watertracker.stats.DailyTotal(d.logDate, sum(d.effectiveMl)) "
            + "from DrinkLog d where d.userId = :userId group by d.logDate")
    List<DailyTotal> sumEffectiveByDate(@Param("userId") UUID userId);

    @Query("select new com.watertracker.stats.UserDailyTotal(d.userId, d.logDate, sum(d.effectiveMl)) "
            + "from DrinkLog d where d.userId in :userIds and d.logDate between :from and :to "
            + "group by d.userId, d.logDate")
    List<UserDailyTotal> sumEffectiveByUserAndDate(@Param("userIds") Collection<UUID> userIds,
            @Param("from") LocalDate from, @Param("to") LocalDate to);

    @Query("select sum(d.effectiveMl) from DrinkLog d where d.userId = :userId and d.logDate = :date")
    Long sumEffectiveOn(@Param("userId") UUID userId, @Param("date") LocalDate date);

    @Modifying
    @Query("delete from DrinkLog d where d.userId = :userId")
    int deleteAllOfUser(@Param("userId") UUID userId);
}
