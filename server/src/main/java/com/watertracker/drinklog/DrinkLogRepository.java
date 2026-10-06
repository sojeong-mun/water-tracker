package com.watertracker.drinklog;

import com.watertracker.stats.DailyTotal;
import java.time.LocalDate;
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

    @Query("select sum(d.effectiveMl) from DrinkLog d where d.userId = :userId and d.logDate = :date")
    Long sumEffectiveOn(@Param("userId") UUID userId, @Param("date") LocalDate date);

    @Modifying
    @Query("delete from DrinkLog d where d.userId = :userId")
    int deleteAllOfUser(@Param("userId") UUID userId);
}
