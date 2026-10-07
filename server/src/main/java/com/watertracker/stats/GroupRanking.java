package com.watertracker.stats;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Collection;
import java.util.Comparator;
import java.util.List;
import java.util.UUID;

public final class GroupRanking {

    public record RankingEntry(UUID userId, String nickname, int rank, int achievedDays, int averageRatePercent) {
    }

    public record ChallengeEntry(UUID userId, String nickname, int rank, int achievedDays, boolean success) {
    }

    private GroupRanking() {
    }

    /** 화면에 보이는 정수 퍼센트로 비교해야 "같은 87%인데 순위가 다름"이 생기지 않는다. */
    public static List<RankingEntry> rank(Collection<MemberHistory> members, LocalDate from, LocalDate to) {
        List<RankingEntry> sorted = members.stream()
                .map(m -> new RankingEntry(m.userId(), m.nickname(), 0, m.achievedDays(from, to),
                        GroupJudge.percent(m.averageRate(from, to))))
                .sorted(Comparator.comparingInt(RankingEntry::achievedDays).reversed()
                        .thenComparing(Comparator.comparingInt(RankingEntry::averageRatePercent).reversed())
                        .thenComparing(RankingEntry::nickname))
                .toList();
        List<RankingEntry> ranked = new ArrayList<>();
        for (int i = 0; i < sorted.size(); i++) {
            RankingEntry e = sorted.get(i);
            RankingEntry prev = i > 0 ? ranked.get(i - 1) : null;
            boolean tie = prev != null && prev.achievedDays() == e.achievedDays()
                    && prev.averageRatePercent() == e.averageRatePercent();
            ranked.add(new RankingEntry(e.userId(), e.nickname(), tie ? prev.rank() : i + 1,
                    e.achievedDays(), e.averageRatePercent()));
        }
        return ranked;
    }

    /** lastCountedDay가 start보다 앞이면(시작 전) 모두 0일로 본다. */
    public static List<ChallengeEntry> challenge(Collection<MemberHistory> members, LocalDate start,
            LocalDate lastCountedDay, int targetDays) {
        List<ChallengeEntry> sorted = members.stream()
                .map(m -> {
                    int days = lastCountedDay.isBefore(start) ? 0 : m.achievedDays(start, lastCountedDay);
                    return new ChallengeEntry(m.userId(), m.nickname(), 0, days, days >= targetDays);
                })
                .sorted(Comparator.comparingInt(ChallengeEntry::achievedDays).reversed()
                        .thenComparing(ChallengeEntry::nickname))
                .toList();
        List<ChallengeEntry> ranked = new ArrayList<>();
        for (int i = 0; i < sorted.size(); i++) {
            ChallengeEntry e = sorted.get(i);
            ChallengeEntry prev = i > 0 ? ranked.get(i - 1) : null;
            boolean tie = prev != null && prev.achievedDays() == e.achievedDays();
            ranked.add(new ChallengeEntry(e.userId(), e.nickname(), tie ? prev.rank() : i + 1,
                    e.achievedDays(), e.success()));
        }
        return ranked;
    }
}
