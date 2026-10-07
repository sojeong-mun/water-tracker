package com.watertracker.group;

import jakarta.persistence.LockModeType;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface FriendGroupRepository extends JpaRepository<FriendGroup, UUID> {

    /** 엔티티 대신 id만 읽는다. 엔티티를 먼저 올리면 뒤이은 lockById가 잠금 후 최신 값이 아닌 캐시를 돌려준다. */
    @Query("select g.id from FriendGroup g where g.inviteCode = :code")
    Optional<UUID> findIdByInviteCode(@Param("code") String code);

    boolean existsByInviteCode(String inviteCode);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select g from FriendGroup g where g.id = :id")
    Optional<FriendGroup> lockById(@Param("id") UUID id);
}
