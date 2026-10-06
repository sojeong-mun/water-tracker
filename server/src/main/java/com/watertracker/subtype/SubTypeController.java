package com.watertracker.subtype;

import com.watertracker.common.CurrentUser;
import com.watertracker.subtype.SubTypeDtos.SubTypeItem;
import com.watertracker.subtype.SubTypeDtos.SubTypeReplaceRequest;
import jakarta.validation.Valid;
import java.util.List;
import java.util.Map;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/me/sub-types")
public class SubTypeController {

    private final SubTypeService subTypeService;

    public SubTypeController(SubTypeService subTypeService) {
        this.subTypeService = subTypeService;
    }

    @GetMapping
    public Map<String, List<SubTypeItem>> getAll(@AuthenticationPrincipal Jwt jwt) {
        return subTypeService.getAll(CurrentUser.id(jwt));
    }

    @PutMapping("/{categoryId}")
    public List<SubTypeItem> replace(@AuthenticationPrincipal Jwt jwt, @PathVariable String categoryId,
            @Valid @RequestBody SubTypeReplaceRequest request) {
        return subTypeService.replace(CurrentUser.id(jwt), categoryId, request.items());
    }
}
