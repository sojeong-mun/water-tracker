package com.watertracker.subtype;

import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface SubTypeCustomizationRepository extends JpaRepository<SubTypeCustomization, UUID> {

    List<SubTypeCustomization> findByUserId(UUID userId);

    boolean existsByUserIdAndCategoryId(UUID userId, String categoryId);
}
