package com.watertracker.drinklog;

import com.watertracker.badge.BadgeResponse;
import com.watertracker.common.ApiException;
import com.watertracker.common.CurrentUser;
import com.watertracker.common.ErrorCode;
import com.watertracker.drinklog.DrinkLogDtos.DrinkLogChangeResponse;
import com.watertracker.drinklog.DrinkLogDtos.DrinkLogRequest;
import com.watertracker.drinklog.DrinkLogDtos.DrinkLogResponse;
import com.watertracker.drinklog.DrinkLogDtos.StreakResponse;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/drink-logs")
public class DrinkLogController {

    private final DrinkLogService drinkLogService;

    public DrinkLogController(DrinkLogService drinkLogService) {
        this.drinkLogService = drinkLogService;
    }

    @GetMapping
    public List<DrinkLogResponse> list(@AuthenticationPrincipal Jwt jwt,
            @RequestParam(required = false) String date,
            @RequestParam(required = false) String from,
            @RequestParam(required = false) String to) {
        UUID userId = CurrentUser.id(jwt);
        List<DrinkLog> logs;
        if (date != null) {
            logs = drinkLogService.findByDate(userId, SummaryController.parseDate(date));
        } else if (from != null && to != null) {
            logs = drinkLogService.findByRange(userId, SummaryController.parseDate(from), SummaryController.parseDate(to));
        } else {
            throw new ApiException(ErrorCode.VALIDATION_ERROR);
        }
        return logs.stream().map(DrinkLogResponse::from).toList();
    }

    @PostMapping
    public ResponseEntity<DrinkLogChangeResponse> create(@AuthenticationPrincipal Jwt jwt,
            @Valid @RequestBody DrinkLogRequest request) {
        DrinkLogService.Change change = drinkLogService.create(CurrentUser.id(jwt), request);
        return ResponseEntity.status(HttpStatus.CREATED).body(toResponse(change));
    }

    @PatchMapping("/{id}")
    public DrinkLogChangeResponse update(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id,
            @Valid @RequestBody DrinkLogRequest request) {
        return toResponse(drinkLogService.update(CurrentUser.id(jwt), id, request));
    }

    @DeleteMapping("/{id}")
    public StreakResponse delete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        return new StreakResponse(drinkLogService.delete(CurrentUser.id(jwt), id));
    }

    private static DrinkLogChangeResponse toResponse(DrinkLogService.Change change) {
        return new DrinkLogChangeResponse(
                DrinkLogResponse.from(change.log()),
                change.evaluation().streak(),
                change.evaluation().newBadges().stream().map(BadgeResponse::from).toList());
    }
}
