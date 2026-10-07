package com.watertracker.group;

import com.watertracker.stats.GroupRanking;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

public final class GroupDtos {

    private GroupDtos() {
    }

    /** 길이 상한은 trim 전 원문 기준의 방어선이다. 실제 1~20자 검사는 서비스에서 trim 후 한다. */
    public record GroupNameRequest(@NotNull @Size(max = 100) String name) {
    }

    public record JoinRequest(@NotNull @Size(max = 20) String inviteCode) {
    }

    public record GroupSummaryResponse(UUID id, String name, int memberCount, int achievedTodayCount, boolean owner) {

        public static GroupSummaryResponse from(GroupService.Summary s, UUID me) {
            return new GroupSummaryResponse(s.group().getId(), s.group().getName(), s.memberCount(),
                    s.achievedTodayCount(), s.group().isOwnedBy(me));
        }
    }

    public record MemberTodayResponse(UUID userId, String nickname, long totalMl, int goalMl, int ratePercent,
            int streak, boolean owner, boolean me) {
    }

    public record GroupDetailResponse(UUID id, String name, String inviteCode, boolean owner, String date,
            List<MemberTodayResponse> members) {

        public static GroupDetailResponse from(GroupService.Board b, UUID me) {
            List<MemberTodayResponse> rows = b.members().stream()
                    .map(m -> new MemberTodayResponse(m.userId(), m.nickname(), m.totalMl(), m.goalMl(),
                            m.ratePercent(), m.streak(), m.owner(), m.userId().equals(me)))
                    .toList();
            return new GroupDetailResponse(b.group().getId(), b.group().getName(), b.group().getInviteCode(),
                    b.group().isOwnedBy(me), b.date().toString(), rows);
        }
    }

    public record InviteCodeResponse(String inviteCode) {
    }

    public record RankingEntryResponse(UUID userId, String nickname, int rank, int achievedDays, int avgRatePercent,
            boolean me) {
    }

    public record RankingResponse(String weekStart, String weekEnd, List<RankingEntryResponse> entries) {

        public static RankingResponse from(GroupService.WeekRanking r, UUID me) {
            List<RankingEntryResponse> rows = r.entries().stream()
                    .map((GroupRanking.RankingEntry e) -> new RankingEntryResponse(e.userId(), e.nickname(), e.rank(),
                            e.achievedDays(), e.averageRatePercent(), e.userId().equals(me)))
                    .toList();
            return new RankingResponse(r.start().toString(), r.end().toString(), rows);
        }
    }
}
