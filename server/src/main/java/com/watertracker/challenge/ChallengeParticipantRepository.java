package com.watertracker.challenge;

import java.time.Instant;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface ChallengeParticipantRepository extends JpaRepository<ChallengeParticipant, UUID> {

    long countByChallengeId(UUID challengeId);

    boolean existsByChallengeIdAndUserId(UUID challengeId, UUID userId);

    List<ChallengeParticipant> findByChallengeIdOrderByJoinedAtAsc(UUID challengeId);

    @Modifying
    @Query(value = """
            insert into challenge_participants (challenge_id, user_id, joined_at) values (:challengeId, :userId, :at)
            on conflict (challenge_id, user_id) do nothing
            """, nativeQuery = true)
    int insertIfAbsent(@Param("challengeId") UUID challengeId, @Param("userId") UUID userId, @Param("at") Instant at);

    @Modifying
    @Query("delete from ChallengeParticipant p where p.challengeId = :challengeId and p.userId = :userId")
    int deleteParticipant(@Param("challengeId") UUID challengeId, @Param("userId") UUID userId);
}
