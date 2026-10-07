package com.watertracker.stats;

import com.watertracker.drinklog.DrinkLogRepository;
import com.watertracker.profile.Profile;
import com.watertracker.profile.ProfileRepository;
import java.time.LocalDate;
import java.util.Collection;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class GroupStatsService {

    /** streak 계산용 전체 기간 시작. 기록 허용 하한(DrinkLogService.MIN_LOGGED_AT)과 같다. */
    public static final LocalDate HISTORY_START = LocalDate.of(2020, 1, 1);

    private final DrinkLogRepository drinkLogs;
    private final DailyGoalRepository dailyGoals;
    private final ProfileRepository profiles;

    public GroupStatsService(DrinkLogRepository drinkLogs, DailyGoalRepository dailyGoals, ProfileRepository profiles) {
        this.drinkLogs = drinkLogs;
        this.dailyGoals = dailyGoals;
        this.profiles = profiles;
    }

    @Transactional(readOnly = true)
    public Map<UUID, MemberHistory> load(Collection<UUID> userIds, LocalDate from, LocalDate to) {
        if (userIds.isEmpty()) {
            return Map.of();
        }
        Map<UUID, Map<LocalDate, Long>> totals = new HashMap<>();
        for (UserDailyTotal t : drinkLogs.sumEffectiveByUserAndDate(userIds, from, to)) {
            totals.computeIfAbsent(t.userId(), k -> new HashMap<>()).put(t.logDate(), t.total());
        }
        Map<UUID, Map<LocalDate, Integer>> snapshots = new HashMap<>();
        for (DailyGoal g : dailyGoals.findByUserIdInAndLogDateBetween(userIds, from, to)) {
            snapshots.computeIfAbsent(g.getUserId(), k -> new HashMap<>()).put(g.getLogDate(), g.getGoalMl());
        }
        Map<UUID, Profile> profileById = profiles.findByUserIdIn(userIds).stream()
                .collect(Collectors.toMap(Profile::getUserId, Function.identity()));

        Map<UUID, MemberHistory> result = new LinkedHashMap<>();
        for (UUID id : userIds) {
            Profile p = profileById.get(id);
            if (p == null) {
                continue;
            }
            result.put(id, new MemberHistory(id, p.getNickname(), p.getDailyGoalMl(),
                    totals.getOrDefault(id, Map.of()), snapshots.getOrDefault(id, Map.of())));
        }
        return result;
    }
}
