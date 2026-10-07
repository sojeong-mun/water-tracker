package com.watertracker.stats;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.Test;

class GroupRankingTest {

    private static final LocalDate MON = LocalDate.parse("2026-10-05");
    private static final LocalDate TUE = LocalDate.parse("2026-10-06");

    private static MemberHistory member(String nickname, long monTotal, long tueTotal) {
        return new MemberHistory(UUID.randomUUID(), nickname, 2000, Map.of(MON, monTotal, TUE, tueTotal), Map.of());
    }

    @Test
    void 달성_일수_평균_달성률_닉네임_순으로_정렬한다() {
        List<GroupRanking.RankingEntry> entries = GroupRanking.rank(List.of(
                member("다", 2000, 0),
                member("가", 2000, 2000),
                member("나", 2000, 1000)), MON, TUE);

        assertThat(entries).extracting(GroupRanking.RankingEntry::nickname).containsExactly("가", "나", "다");
        assertThat(entries).extracting(GroupRanking.RankingEntry::rank).containsExactly(1, 2, 3);
        assertThat(entries).extracting(GroupRanking.RankingEntry::achievedDays).containsExactly(2, 1, 1);
        assertThat(entries).extracting(GroupRanking.RankingEntry::averageRatePercent).containsExactly(100, 75, 50);
    }

    @Test
    void 달성_일수와_평균이_같으면_같은_순위() {
        List<GroupRanking.RankingEntry> entries = GroupRanking.rank(List.of(
                member("나", 2000, 1000),
                member("가", 1000, 2000),
                member("다", 0, 0)), MON, TUE);

        assertThat(entries).extracting(GroupRanking.RankingEntry::nickname).containsExactly("가", "나", "다");
        assertThat(entries).extracting(GroupRanking.RankingEntry::rank).containsExactly(1, 1, 3);
    }

    @Test
    void 챌린지는_달성_일수로_순위와_성공을_정한다() {
        List<GroupRanking.ChallengeEntry> entries = GroupRanking.challenge(List.of(
                member("나", 2000, 0),
                member("가", 2000, 2000)), MON, TUE, 2);

        assertThat(entries).extracting(GroupRanking.ChallengeEntry::nickname).containsExactly("가", "나");
        assertThat(entries).extracting(GroupRanking.ChallengeEntry::success).containsExactly(true, false);
        assertThat(entries).extracting(GroupRanking.ChallengeEntry::rank).containsExactly(1, 2);
    }

    @Test
    void 시작_전_챌린지는_모두_0일_공동_1위() {
        List<GroupRanking.ChallengeEntry> entries = GroupRanking.challenge(List.of(
                member("나", 2000, 2000),
                member("가", 2000, 2000)), TUE, MON, 1);

        assertThat(entries).extracting(GroupRanking.ChallengeEntry::achievedDays).containsExactly(0, 0);
        assertThat(entries).extracting(GroupRanking.ChallengeEntry::rank).containsExactly(1, 1);
        assertThat(entries).extracting(GroupRanking.ChallengeEntry::success).containsExactly(false, false);
    }
}
