package com.watertracker.subtype;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;

public final class SubTypeDtos {

    private SubTypeDtos() {
    }

    public record SubTypeItem(String id, String label, boolean isDefault) {
    }

    public record SubTypeInput(@NotBlank @Size(max = 40) String id, @NotBlank @Size(max = 12) String label) {
    }

    public record SubTypeReplaceRequest(@NotNull @Size(max = 20) List<@NotNull @Valid SubTypeInput> items) {
    }
}
