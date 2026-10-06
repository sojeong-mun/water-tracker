package com.watertracker.drinklog;

import com.watertracker.common.CurrentUser;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class DataResetController {

    private final DataResetService dataResetService;

    public DataResetController(DataResetService dataResetService) {
        this.dataResetService = dataResetService;
    }

    @PostMapping("/api/v1/me/reset-data")
    public ResponseEntity<Void> reset(@AuthenticationPrincipal Jwt jwt) {
        dataResetService.reset(CurrentUser.id(jwt));
        return ResponseEntity.noContent().build();
    }
}
