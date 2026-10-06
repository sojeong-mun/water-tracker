package com.watertracker.badge;

import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface BadgeRepository extends JpaRepository<Badge, UUID> {

    List<Badge> findByUserIdOrderBySortOrderAsc(UUID userId);

    List<Badge> findByUserIdAndAchievedFalse(UUID userId);
}
