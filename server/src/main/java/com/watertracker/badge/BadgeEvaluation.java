package com.watertracker.badge;

import java.util.List;

public record BadgeEvaluation(int streak, List<Badge> newBadges) {
}
