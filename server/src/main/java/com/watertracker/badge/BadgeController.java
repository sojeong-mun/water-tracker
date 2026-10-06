package com.watertracker.badge;

import com.watertracker.common.CurrentUser;
import java.util.List;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class BadgeController {

    private final BadgeService badgeService;

    public BadgeController(BadgeService badgeService) {
        this.badgeService = badgeService;
    }

    @GetMapping("/api/v1/me/badges")
    public List<BadgeResponse> list(@AuthenticationPrincipal Jwt jwt) {
        return badgeService.list(CurrentUser.id(jwt)).stream().map(BadgeResponse::from).toList();
    }
}
