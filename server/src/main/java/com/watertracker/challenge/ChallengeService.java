package com.watertracker.challenge;

import com.watertracker.challenge.ChallengeDtos.ChallengeCreateRequest;
import com.watertracker.common.ApiException;
import com.watertracker.common.ErrorCode;
import com.watertracker.common.KstDates;
import com.watertracker.group.FriendGroup;
import com.watertracker.group.GroupService;
import com.watertracker.stats.GroupRanking;
import com.watertracker.stats.GroupStatsService;
import com.watertracker.stats.MemberHistory;
import java.time.Clock;
import java.time.LocalDate;
import java.time.format.DateTimeParseException;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class ChallengeService {

    /** myAchievedDays: 참여 중이고 시작된 챌린지에서만 값이 있다. */
    public record ChallengeView(Challenge challenge, ChallengeStatus status, int participantCount, boolean joined,
            Integer myAchievedDays) {
    }

    public record ChallengeResult(Challenge challenge, ChallengeStatus status, boolean joined, boolean groupOwner,
            List<GroupRanking.ChallengeEntry> entries) {
    }

    static final int MAX_DAYS = 31;
    static final int MAX_TITLE_LENGTH = 20;
    static final int MAX_BET_LENGTH = 50;

    private final ChallengeRepository challenges;
    private final ChallengeParticipantRepository participants;
    private final GroupService groupService;
    private final GroupStatsService stats;
    private final Clock clock;

    public ChallengeService(ChallengeRepository challenges, ChallengeParticipantRepository participants,
            GroupService groupService, GroupStatsService stats, Clock clock) {
        this.challenges = challenges;
        this.participants = participants;
        this.groupService = groupService;
        this.stats = stats;
        this.clock = clock;
    }

    @Transactional(readOnly = true)
    public List<ChallengeView> list(UUID userId, UUID groupId) {
        groupService.requireMember(userId, groupId);
        LocalDate today = KstDates.today(clock);
        return challenges.findByGroupIdOrderByCreatedAtDesc(groupId).stream()
                .map(c -> view(c, userId, today))
                .toList();
    }

    @Transactional
    public ChallengeView create(UUID userId, UUID groupId, ChallengeCreateRequest req) {
        LocalDate today = KstDates.today(clock);
        LocalDate start = parseDate(req.startDate());
        LocalDate end = parseDate(req.endDate());
        long days = ChronoUnit.DAYS.between(start, end) + 1;
        if (!start.isAfter(today) || days < 1 || days > MAX_DAYS || req.targetDays() > days) {
            throw new ApiException(ErrorCode.VALIDATION_ERROR);
        }
        String title = req.title().trim();
        String bet = req.betText() == null ? "" : req.betText().trim();
        if (title.isEmpty() || title.length() > MAX_TITLE_LENGTH || bet.length() > MAX_BET_LENGTH) {
            throw new ApiException(ErrorCode.VALIDATION_ERROR);
        }
        FriendGroup group = groupService.lockMember(userId, groupId);
        groupService.checkOwner(group, userId);
        if (challenges.existsByGroupIdAndEndDateGreaterThanEqual(groupId, today)) {
            throw new ApiException(ErrorCode.ACTIVE_CHALLENGE_EXISTS);
        }
        Challenge saved = challenges.save(Challenge.create(groupId, userId, title, bet, start, end,
                req.targetDays(), clock.instant()));
        return view(saved, userId, today);
    }

    @Transactional(readOnly = true)
    public ChallengeResult detail(UUID userId, UUID challengeId) {
        Challenge c = find(challengeId);
        FriendGroup group = groupService.requireMember(userId, c.getGroupId());
        LocalDate today = KstDates.today(clock);
        LocalDate lastCounted = lastCountedDay(c, today);
        List<UUID> ids = participants.findByChallengeIdOrderByJoinedAtAsc(challengeId).stream()
                .map(ChallengeParticipant::getUserId)
                .toList();
        List<GroupRanking.ChallengeEntry> entries = GroupRanking.challenge(
                stats.load(ids, c.getStartDate(), lastCounted).values(), c.getStartDate(), lastCounted,
                c.getTargetDays());
        return new ChallengeResult(c, c.status(today), ids.contains(userId), group.isOwnedBy(userId), entries);
    }

    @Transactional
    public void delete(UUID userId, UUID challengeId) {
        Challenge c = find(challengeId);
        FriendGroup group = groupService.lockMember(userId, c.getGroupId());
        groupService.checkOwner(group, userId);
        requireUpcoming(c);
        challenges.delete(c);
    }

    @Transactional
    public void join(UUID userId, UUID challengeId) {
        Challenge c = find(challengeId);
        groupService.lockMember(userId, c.getGroupId());
        requireUpcoming(c);
        participants.insertIfAbsent(challengeId, userId, clock.instant());
    }

    @Transactional
    public void cancel(UUID userId, UUID challengeId) {
        Challenge c = find(challengeId);
        groupService.lockMember(userId, c.getGroupId());
        requireUpcoming(c);
        participants.deleteParticipant(challengeId, userId);
    }

    private ChallengeView view(Challenge c, UUID userId, LocalDate today) {
        ChallengeStatus status = c.status(today);
        boolean joined = participants.existsByChallengeIdAndUserId(c.getId(), userId);
        Integer myAchievedDays = null;
        if (joined && status != ChallengeStatus.UPCOMING) {
            LocalDate lastCounted = lastCountedDay(c, today);
            MemberHistory me = stats.load(List.of(userId), c.getStartDate(), lastCounted).get(userId);
            myAchievedDays = me == null ? 0 : me.achievedDays(c.getStartDate(), lastCounted);
        }
        return new ChallengeView(c, status, (int) participants.countByChallengeId(c.getId()), joined,
                myAchievedDays);
    }

    private static LocalDate lastCountedDay(Challenge c, LocalDate today) {
        return today.isBefore(c.getEndDate()) ? today : c.getEndDate();
    }

    private void requireUpcoming(Challenge c) {
        if (c.status(KstDates.today(clock)) != ChallengeStatus.UPCOMING) {
            throw new ApiException(ErrorCode.CHALLENGE_NOT_JOINABLE);
        }
    }

    private Challenge find(UUID challengeId) {
        return challenges.findById(challengeId).orElseThrow(() -> new ApiException(ErrorCode.NOT_FOUND));
    }

    private static LocalDate parseDate(String value) {
        try {
            return LocalDate.parse(value);
        } catch (DateTimeParseException e) {
            throw new ApiException(ErrorCode.VALIDATION_ERROR);
        }
    }
}
