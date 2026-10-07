package com.watertracker.group;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "friend_groups")
public class FriendGroup {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    private String name;
    private String inviteCode;
    private UUID ownerId;
    private Instant createdAt;

    protected FriendGroup() {
    }

    public static FriendGroup create(String name, String inviteCode, UUID ownerId, Instant now) {
        FriendGroup g = new FriendGroup();
        g.name = name;
        g.inviteCode = inviteCode;
        g.ownerId = ownerId;
        g.createdAt = now;
        return g;
    }

    public boolean isOwnedBy(UUID userId) {
        return ownerId.equals(userId);
    }

    public void rename(String name) { this.name = name; }
    public void changeInviteCode(String inviteCode) { this.inviteCode = inviteCode; }
    public void transferOwnership(UUID ownerId) { this.ownerId = ownerId; }

    public UUID getId() { return id; }
    public String getName() { return name; }
    public String getInviteCode() { return inviteCode; }
    public UUID getOwnerId() { return ownerId; }
}
