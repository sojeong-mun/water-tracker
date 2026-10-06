package com.watertracker.subtype;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.util.UUID;

@Entity
@Table(name = "sub_type_customizations")
public class SubTypeCustomization {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    private UUID userId;
    private String categoryId;

    protected SubTypeCustomization() {
    }

    public SubTypeCustomization(UUID userId, String categoryId) {
        this.userId = userId;
        this.categoryId = categoryId;
    }

    public String getCategoryId() {
        return categoryId;
    }
}
