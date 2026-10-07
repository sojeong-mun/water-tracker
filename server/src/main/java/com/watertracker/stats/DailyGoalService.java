package com.watertracker.stats;

import com.watertracker.common.KstDates;
import com.watertracker.profile.ProfileRepository;
import java.time.Clock;
import java.time.LocalDate;
import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class DailyGoalService {

    private final DailyGoalRepository dailyGoals;
    private final ProfileRepository profiles;
    private final Clock clock;

    public DailyGoalService(DailyGoalRepository dailyGoals, ProfileRepository profiles, Clock clock) {
        this.dailyGoals = dailyGoals;
        this.profiles = profiles;
        this.clock = clock;
    }

    /** 이미 있는 날은 건드리지 않는다. 목표를 나중에 바꿔도 그날 판정이 소급 변경되지 않게 하기 위해서다. */
    @Transactional
    public void ensure(UUID userId, LocalDate date) {
        profiles.findByUserId(userId)
                .ifPresent(p -> dailyGoals.insertIfAbsent(userId, date, p.getDailyGoalMl()));
    }

    @Transactional
    public void upsertToday(UUID userId, int goalMl) {
        dailyGoals.upsert(userId, KstDates.today(clock), goalMl);
    }
}
