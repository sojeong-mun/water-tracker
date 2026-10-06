package com.watertracker.drinklog;

import com.watertracker.badge.BadgeRepository;
import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class DataResetService {

    private final DrinkLogRepository drinkLogs;
    private final BadgeRepository badges;

    public DataResetService(DrinkLogRepository drinkLogs, BadgeRepository badges) {
        this.drinkLogs = drinkLogs;
        this.badges = badges;
    }

    @Transactional
    public void reset(UUID userId) {
        drinkLogs.deleteAllOfUser(userId);
        badges.resetAllOfUser(userId);
    }
}
