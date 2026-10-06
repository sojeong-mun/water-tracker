package com.watertracker.subtype;

import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface SubTypeRepository extends JpaRepository<SubType, UUID> {

    List<SubType> findByUserIdOrderBySortOrderAsc(UUID userId);
}
