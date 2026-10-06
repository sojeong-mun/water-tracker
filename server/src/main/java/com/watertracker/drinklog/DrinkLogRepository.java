package com.watertracker.drinklog;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface DrinkLogRepository extends JpaRepository<DrinkLog, UUID> {

    List<DrinkLog> findByUserIdAndLogDateOrderByLoggedAtAsc(UUID userId, LocalDate logDate);

    List<DrinkLog> findByUserIdAndLogDateBetweenOrderByLoggedAtAsc(UUID userId, LocalDate from, LocalDate to);

    Optional<DrinkLog> findByIdAndUserId(UUID id, UUID userId);

    long countByUserId(UUID userId);
}
