package com.watertracker.group;

import com.watertracker.auth.UserRepository;
import com.watertracker.common.ApiException;
import com.watertracker.common.ErrorCode;
import com.watertracker.common.KstDates;
import com.watertracker.stats.GroupJudge;
import com.watertracker.stats.GroupRanking;
import com.watertracker.stats.GroupStatsService;
import com.watertracker.stats.MemberHistory;
import java.time.Clock;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.temporal.TemporalAdjusters;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class GroupService {

    public record MemberToday(UUID userId, String nickname, long totalMl, int goalMl, int ratePercent, int streak,
            boolean owner) {
    }

    public record Board(FriendGroup group, LocalDate date, List<MemberToday> members) {
    }

    public record Summary(FriendGroup group, int memberCount, int achievedTodayCount) {
    }

    public record WeekRanking(LocalDate start, LocalDate end, List<GroupRanking.RankingEntry> entries) {
    }

    static final int MAX_MEMBERS = 10;
    static final int MAX_GROUPS_PER_USER = 3;
    static final int MAX_NAME_LENGTH = 20;
    private static final int CODE_ATTEMPTS = 5;

    private final FriendGroupRepository groups;
    private final GroupMemberRepository members;
    private final UserRepository users;
    private final InviteCodeGenerator codes;
    private final GroupStatsService stats;
    private final Clock clock;

    public GroupService(FriendGroupRepository groups, GroupMemberRepository members, UserRepository users,
            InviteCodeGenerator codes, GroupStatsService stats, Clock clock) {
        this.groups = groups;
        this.members = members;
        this.users = users;
        this.codes = codes;
        this.stats = stats;
        this.clock = clock;
    }

    /** 1인 그룹 수 제한은 사용자 행 잠금으로, 그룹 인원 제한은 그룹 행 잠금으로 직렬화한다 (스펙 4장 동시성). */
    @Transactional
    public FriendGroup create(UUID userId, String rawName) {
        String name = normalizeName(rawName);
        lockUser(userId);
        if (members.countByUserId(userId) >= MAX_GROUPS_PER_USER) {
            throw new ApiException(ErrorCode.GROUP_LIMIT_EXCEEDED);
        }
        FriendGroup group = groups.save(FriendGroup.create(name, uniqueCode(), userId, clock.instant()));
        members.save(GroupMember.create(group.getId(), userId, clock.instant()));
        return group;
    }

    @Transactional
    public FriendGroup join(UUID userId, String rawCode) {
        String code = rawCode == null ? "" : rawCode.trim().toUpperCase(Locale.ROOT);
        UUID groupId = groups.findIdByInviteCode(code)
                .orElseThrow(() -> new ApiException(ErrorCode.INVALID_INVITE_CODE));
        lockUser(userId);
        FriendGroup group = groups.lockById(groupId)
                .orElseThrow(() -> new ApiException(ErrorCode.INVALID_INVITE_CODE));
        // 잠금을 기다리는 사이 코드가 재발급됐을 수 있다
        if (!group.getInviteCode().equals(code)) {
            throw new ApiException(ErrorCode.INVALID_INVITE_CODE);
        }
        if (members.existsByGroupIdAndUserId(groupId, userId)) {
            throw new ApiException(ErrorCode.ALREADY_GROUP_MEMBER);
        }
        if (members.countByGroupId(groupId) >= MAX_MEMBERS) {
            throw new ApiException(ErrorCode.GROUP_FULL);
        }
        if (members.countByUserId(userId) >= MAX_GROUPS_PER_USER) {
            throw new ApiException(ErrorCode.GROUP_LIMIT_EXCEEDED);
        }
        members.save(GroupMember.create(groupId, userId, clock.instant()));
        return group;
    }

    @Transactional(readOnly = true)
    public List<Summary> list(UUID userId) {
        LocalDate today = KstDates.today(clock);
        List<Summary> result = new ArrayList<>();
        for (GroupMember mine : members.findByUserIdOrderByJoinedAtAsc(userId)) {
            FriendGroup group = groups.findById(mine.getGroupId()).orElseThrow();
            List<UUID> ids = memberIds(group.getId());
            int achieved = (int) stats.load(ids, today, today).values().stream()
                    .filter(h -> h.achieved(today))
                    .count();
            result.add(new Summary(group, ids.size(), achieved));
        }
        return result;
    }

    @Transactional(readOnly = true)
    public Board board(UUID userId, UUID groupId) {
        FriendGroup group = requireMember(userId, groupId);
        LocalDate today = KstDates.today(clock);
        Map<UUID, MemberHistory> histories = stats.load(memberIds(groupId), GroupStatsService.HISTORY_START, today);
        List<MemberToday> rows = histories.values().stream()
                .map(h -> new MemberToday(h.userId(), h.nickname(), h.total(today), h.judgedGoal(today),
                        GroupJudge.percent(h.rate(today)), h.streak(today), group.isOwnedBy(h.userId())))
                .toList();
        return new Board(group, today, rows);
    }

    public FriendGroup requireMember(UUID userId, UUID groupId) {
        return groups.findById(groupId)
                .filter(g -> members.existsByGroupIdAndUserId(groupId, userId))
                .orElseThrow(() -> new ApiException(ErrorCode.NOT_FOUND));
    }

    public FriendGroup lockMember(UUID userId, UUID groupId) {
        return groups.lockById(groupId)
                .filter(g -> members.existsByGroupIdAndUserId(groupId, userId))
                .orElseThrow(() -> new ApiException(ErrorCode.NOT_FOUND));
    }

    public void checkOwner(FriendGroup group, UUID userId) {
        if (!group.isOwnedBy(userId)) {
            throw new ApiException(ErrorCode.NOT_GROUP_OWNER);
        }
    }

    public List<UUID> memberIds(UUID groupId) {
        return members.findByGroupIdOrderByJoinedAtAsc(groupId).stream().map(GroupMember::getUserId).toList();
    }

    String uniqueCode() {
        for (int i = 0; i < CODE_ATTEMPTS; i++) {
            String code = codes.next();
            if (!groups.existsByInviteCode(code)) {
                return code;
            }
        }
        throw new IllegalStateException("초대코드 생성 실패");
    }

    static String normalizeName(String raw) {
        String name = raw == null ? "" : raw.trim();
        if (name.isEmpty() || name.length() > MAX_NAME_LENGTH) {
            throw new ApiException(ErrorCode.VALIDATION_ERROR);
        }
        return name;
    }

    @Transactional
    public FriendGroup rename(UUID userId, UUID groupId, String rawName) {
        String name = normalizeName(rawName);
        FriendGroup group = lockMember(userId, groupId);
        checkOwner(group, userId);
        group.rename(name);
        return group;
    }

    @Transactional
    public String regenerateInviteCode(UUID userId, UUID groupId) {
        FriendGroup group = lockMember(userId, groupId);
        checkOwner(group, userId);
        group.changeInviteCode(uniqueCode());
        return group.getInviteCode();
    }

    @Transactional
    public void delete(UUID userId, UUID groupId) {
        FriendGroup group = lockMember(userId, groupId);
        checkOwner(group, userId);
        groups.delete(group);
    }

    @Transactional
    public void leave(UUID userId, UUID groupId) {
        FriendGroup group = lockMember(userId, groupId);
        removeMember(groupId, userId);
        List<GroupMember> rest = members.findByGroupIdOrderByJoinedAtAsc(groupId);
        if (rest.isEmpty()) {
            groups.delete(group);
        } else if (group.isOwnedBy(userId)) {
            group.transferOwnership(rest.get(0).getUserId());
        }
    }

    @Transactional
    public void kick(UUID userId, UUID groupId, UUID targetId) {
        FriendGroup group = lockMember(userId, groupId);
        checkOwner(group, userId);
        if (targetId.equals(userId)) {
            throw new ApiException(ErrorCode.VALIDATION_ERROR);
        }
        if (!members.existsByGroupIdAndUserId(groupId, targetId)) {
            throw new ApiException(ErrorCode.NOT_FOUND);
        }
        removeMember(groupId, targetId);
    }

    /** 탈퇴·강퇴로 내기를 피할 수 있는 점은 스펙 9장 리스크로 허용했다. */
    private void removeMember(UUID groupId, UUID userId) {
        members.deleteChallengeParticipations(groupId, userId);
        members.deleteMember(groupId, userId);
    }

    private void lockUser(UUID userId) {
        users.lockById(userId).orElseThrow(() -> new ApiException(ErrorCode.NOT_FOUND));
    }

    @Transactional(readOnly = true)
    public WeekRanking ranking(UUID userId, UUID groupId, String week) {
        boolean last = switch (week) {
            case "this" -> false;
            case "last" -> true;
            default -> throw new ApiException(ErrorCode.VALIDATION_ERROR);
        };
        requireMember(userId, groupId);
        LocalDate today = KstDates.today(clock);
        LocalDate monday = today.with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY));
        LocalDate start = last ? monday.minusWeeks(1) : monday;
        LocalDate end = start.plusDays(6);
        // 이번 주 평균 달성률은 아직 오지 않은 날을 0%로 세지 않도록 오늘까지만 나눈다
        LocalDate lastCounted = last ? end : today;
        Map<UUID, MemberHistory> histories = stats.load(memberIds(groupId), start, lastCounted);
        return new WeekRanking(start, end, GroupRanking.rank(histories.values(), start, lastCounted));
    }
}
