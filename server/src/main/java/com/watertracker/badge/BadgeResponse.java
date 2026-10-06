package com.watertracker.badge;

import java.util.UUID;

public record BadgeResponse(
        UUID id,
        String label,
        String description,
        String conditionType,
        int conditionValue,
        boolean achieved,
        String achievedAt,
        int sortOrder) {

    public static BadgeResponse from(Badge b) {
        return new BadgeResponse(b.getId(), b.getLabel(), b.getDescription(), b.getConditionType(),
                b.getConditionValue(), b.isAchieved(), b.getAchievedAt() == null ? null : b.getAchievedAt().toString(),
                b.getSortOrder());
    }
}
