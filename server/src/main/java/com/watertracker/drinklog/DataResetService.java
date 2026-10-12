package com.watertracker.drinklog;

import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class DataResetService {

    private final DrinkLogRepository drinkLogs;

    public DataResetService(DrinkLogRepository drinkLogs) {
        this.drinkLogs = drinkLogs;
    }

    @Transactional
    public void reset(UUID userId) {
        drinkLogs.deleteAllOfUser(userId);
    }
}
