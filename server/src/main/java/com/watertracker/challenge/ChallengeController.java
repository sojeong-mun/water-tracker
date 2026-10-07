package com.watertracker.challenge;

import com.watertracker.challenge.ChallengeDtos.ChallengeCreateRequest;
import com.watertracker.challenge.ChallengeDtos.ChallengeDetailResponse;
import com.watertracker.challenge.ChallengeDtos.ChallengeSummaryResponse;
import com.watertracker.common.CurrentUser;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class ChallengeController {

    private final ChallengeService challengeService;

    public ChallengeController(ChallengeService challengeService) {
        this.challengeService = challengeService;
    }

    @GetMapping("/api/v1/groups/{groupId}/challenges")
    public List<ChallengeSummaryResponse> list(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID groupId) {
        return challengeService.list(CurrentUser.id(jwt), groupId).stream()
                .map(ChallengeSummaryResponse::from)
                .toList();
    }

    @PostMapping("/api/v1/groups/{groupId}/challenges")
    public ResponseEntity<ChallengeSummaryResponse> create(@AuthenticationPrincipal Jwt jwt,
            @PathVariable UUID groupId, @Valid @RequestBody ChallengeCreateRequest request) {
        ChallengeService.ChallengeView created = challengeService.create(CurrentUser.id(jwt), groupId, request);
        return ResponseEntity.status(HttpStatus.CREATED).body(ChallengeSummaryResponse.from(created));
    }

    @GetMapping("/api/v1/challenges/{id}")
    public ChallengeDetailResponse detail(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        UUID me = CurrentUser.id(jwt);
        return ChallengeDetailResponse.from(challengeService.detail(me, id), me);
    }

    @DeleteMapping("/api/v1/challenges/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        challengeService.delete(CurrentUser.id(jwt), id);
    }

    @PostMapping("/api/v1/challenges/{id}/participants/me")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void join(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        challengeService.join(CurrentUser.id(jwt), id);
    }

    @DeleteMapping("/api/v1/challenges/{id}/participants/me")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void cancel(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        challengeService.cancel(CurrentUser.id(jwt), id);
    }
}
