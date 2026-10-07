package com.watertracker.group;

import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface GroupMemberRepository extends JpaRepository<GroupMember, UUID> {

    long countByUserId(UUID userId);

    long countByGroupId(UUID groupId);

    boolean existsByGroupIdAndUserId(UUID groupId, UUID userId);

    List<GroupMember> findByUserIdOrderByJoinedAtAsc(UUID userId);

    List<GroupMember> findByGroupIdOrderByJoinedAtAsc(UUID groupId);

    @Modifying
    @Query("delete from GroupMember m where m.groupId = :groupId and m.userId = :userId")
    int deleteMember(@Param("groupId") UUID groupId, @Param("userId") UUID userId);

    @Modifying
    @Query(value = """
            delete from challenge_participants p using challenges c
            where p.challenge_id = c.id and c.group_id = :groupId and p.user_id = :userId
            """, nativeQuery = true)
    int deleteChallengeParticipations(@Param("groupId") UUID groupId, @Param("userId") UUID userId);
}
