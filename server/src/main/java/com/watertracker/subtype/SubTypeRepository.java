package com.watertracker.subtype;

import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface SubTypeRepository extends JpaRepository<SubType, UUID> {

    List<SubType> findByUserIdOrderBySortOrderAsc(UUID userId);

    @Modifying
    @Query("delete from SubType s where s.userId = :userId and s.categoryId = :categoryId")
    int deleteCategory(@Param("userId") UUID userId, @Param("categoryId") String categoryId);
}
