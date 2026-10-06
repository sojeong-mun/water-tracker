package com.watertracker.badge;

import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface BadgeRepository extends JpaRepository<Badge, UUID> {

    List<Badge> findByUserIdOrderBySortOrderAsc(UUID userId);

    List<Badge> findByUserIdAndAchievedFalse(UUID userId);

    @Modifying
    @Query("update Badge b set b.achieved = false, b.achievedAt = null where b.userId = :userId")
    int resetAllOfUser(@Param("userId") UUID userId);
}
