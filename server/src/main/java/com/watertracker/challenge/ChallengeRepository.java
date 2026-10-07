package com.watertracker.challenge;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ChallengeRepository extends JpaRepository<Challenge, UUID> {

    List<Challenge> findByGroupIdOrderByCreatedAtDesc(UUID groupId);

    boolean existsByGroupIdAndEndDateGreaterThanEqual(UUID groupId, LocalDate date);
}
