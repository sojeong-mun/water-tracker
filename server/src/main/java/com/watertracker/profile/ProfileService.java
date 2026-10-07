package com.watertracker.profile;

import com.watertracker.common.ApiException;
import com.watertracker.common.ErrorCode;
import com.watertracker.profile.ProfileDtos.ProfileUpdateRequest;
import com.watertracker.stats.DailyGoalService;
import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class ProfileService {

    private static final int MAX_NICKNAME_LENGTH = 12;

    private final ProfileRepository profiles;
    private final DailyGoalService dailyGoalService;

    public ProfileService(ProfileRepository profiles, DailyGoalService dailyGoalService) {
        this.profiles = profiles;
        this.dailyGoalService = dailyGoalService;
    }

    @Transactional(readOnly = true)
    public Profile get(UUID userId) {
        return profiles.findByUserId(userId).orElseThrow(() -> new ApiException(ErrorCode.NOT_FOUND));
    }

    @Transactional
    public Profile update(UUID userId, ProfileUpdateRequest req) {
        Profile p = get(userId);
        int goalBefore = p.getDailyGoalMl();
        if (req.nickname() != null) {
            String nickname = req.nickname().trim();
            if (nickname.isEmpty() || nickname.length() > MAX_NICKNAME_LENGTH) {
                throw new ApiException(ErrorCode.VALIDATION_ERROR);
            }
            p.setNickname(nickname);
        }
        if (req.weightKg() != null) p.setWeightKg(req.weightKg());
        if (req.gender() != null) p.setGender(req.gender());
        if (req.wakeTime() != null) p.setWakeTime(req.wakeTime());
        if (req.sleepTime() != null) p.setSleepTime(req.sleepTime());
        if (req.goalIsManual() != null) p.setGoalIsManual(req.goalIsManual());
        if (req.dailyGoalMl() != null) p.setDailyGoalMl(req.dailyGoalMl());
        if (req.notiEnabled() != null) p.setNotiEnabled(req.notiEnabled());
        if (req.notiStart() != null) p.setNotiStart(req.notiStart());
        if (req.notiEnd() != null) p.setNotiEnd(req.notiEnd());
        if (req.notiIntervalMin() != null) p.setNotiIntervalMin(req.notiIntervalMin());

        // 체중이 바뀌었거나 자동 모드로 전환할 때만 재계산한다. 닉네임만 바꿔도 재계산하면
        // 체중 미입력 가입자(60kg·2000ml)의 목표가 1980으로 바뀐다.
        boolean recalc = !p.isGoalIsManual()
                && (req.weightKg() != null || Boolean.FALSE.equals(req.goalIsManual()));
        if (recalc) {
            p.setDailyGoalMl(GoalCalculator.autoGoal(p.getWeightKg()));
        }
        if (p.getDailyGoalMl() != goalBefore) {
            dailyGoalService.upsertToday(userId, p.getDailyGoalMl());
        }
        return p;
    }
}
