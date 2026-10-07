package com.watertracker.group;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "group_members")
public class GroupMember {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    private UUID groupId;
    private UUID userId;
    private Instant joinedAt;

    protected GroupMember() {
    }

    public static GroupMember create(UUID groupId, UUID userId, Instant now) {
        GroupMember m = new GroupMember();
        m.groupId = groupId;
        m.userId = userId;
        m.joinedAt = now;
        return m;
    }

    public UUID getGroupId() { return groupId; }
    public UUID getUserId() { return userId; }
}
