package com.watertracker.challenge;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

public final class ChallengeDtos {

    private ChallengeDtos() {
    }

    /** 길이 상한은 trim 전 방어선이다. 실제 제목 1~20자·내기 0~50자 검사는 서비스에서 trim 후 한다. */
    public record ChallengeCreateRequest(
            @NotNull @Size(max = 100) String title,
            @Size(max = 200) String betText,
            @NotNull String startDate,
            @NotNull String endDate,
            @NotNull @Min(1) @Max(31) Integer targetDays) {
    }

    public record ChallengeSummaryResponse(UUID id, String title, String betText, String startDate, String endDate,
            int targetDays, String status, int participantCount, boolean joined, Integer myAchievedDays) {

        public static ChallengeSummaryResponse from(ChallengeService.ChallengeView v) {
            Challenge c = v.challenge();
            return new ChallengeSummaryResponse(c.getId(), c.getTitle(), c.getBetText(), c.getStartDate().toString(),
                    c.getEndDate().toString(), c.getTargetDays(), v.status().json(), v.participantCount(), v.joined(),
                    v.myAchievedDays());
        }
    }

    public record ChallengeParticipantResponse(UUID userId, String nickname, int rank, int achievedDays,
            boolean success, boolean me) {
    }

    public record ChallengeDetailResponse(UUID id, UUID groupId, String title, String betText, String startDate,
            String endDate, int targetDays, String status, boolean joined, boolean owner,
            List<ChallengeParticipantResponse> participants) {

        public static ChallengeDetailResponse from(ChallengeService.ChallengeResult r, UUID me) {
            Challenge c = r.challenge();
            List<ChallengeParticipantResponse> rows = r.entries().stream()
                    .map(e -> new ChallengeParticipantResponse(e.userId(), e.nickname(), e.rank(), e.achievedDays(),
                            e.success(), e.userId().equals(me)))
                    .toList();
            return new ChallengeDetailResponse(c.getId(), c.getGroupId(), c.getTitle(), c.getBetText(),
                    c.getStartDate().toString(), c.getEndDate().toString(), c.getTargetDays(), r.status().json(),
                    r.joined(), r.groupOwner(), rows);
        }
    }
}
