package com.watertracker.group;

import com.watertracker.common.CurrentUser;
import com.watertracker.common.RateLimiter;
import com.watertracker.group.GroupDtos.GroupDetailResponse;
import com.watertracker.group.GroupDtos.GroupNameRequest;
import com.watertracker.group.GroupDtos.GroupSummaryResponse;
import com.watertracker.group.GroupDtos.JoinRequest;
import jakarta.validation.Valid;
import java.time.Duration;
import java.util.List;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/groups")
public class GroupController {

    /** 8자 코드 무차별 대입 방지 (스펙 3.2). */
    private static final int JOIN_LIMIT = 10;
    private static final Duration JOIN_WINDOW = Duration.ofMinutes(1);

    private final GroupService groupService;
    private final RateLimiter rateLimiter;

    public GroupController(GroupService groupService, RateLimiter rateLimiter) {
        this.groupService = groupService;
        this.rateLimiter = rateLimiter;
    }

    @GetMapping
    public List<GroupSummaryResponse> list(@AuthenticationPrincipal Jwt jwt) {
        UUID me = CurrentUser.id(jwt);
        return groupService.list(me).stream().map(s -> GroupSummaryResponse.from(s, me)).toList();
    }

    @PostMapping
    public ResponseEntity<GroupDetailResponse> create(@AuthenticationPrincipal Jwt jwt,
            @Valid @RequestBody GroupNameRequest request) {
        UUID me = CurrentUser.id(jwt);
        FriendGroup group = groupService.create(me, request.name());
        return ResponseEntity.status(HttpStatus.CREATED).body(detail(me, group.getId()));
    }

    @PostMapping("/join")
    public GroupDetailResponse join(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody JoinRequest request) {
        UUID me = CurrentUser.id(jwt);
        rateLimiter.check("group-join:" + me, JOIN_LIMIT, JOIN_WINDOW);
        FriendGroup group = groupService.join(me, request.inviteCode());
        return detail(me, group.getId());
    }

    @GetMapping("/{id}")
    public GroupDetailResponse get(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        return detail(CurrentUser.id(jwt), id);
    }

    private GroupDetailResponse detail(UUID me, UUID groupId) {
        return GroupDetailResponse.from(groupService.board(me, groupId), me);
    }
}
