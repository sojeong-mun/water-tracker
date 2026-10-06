package com.watertracker.subtype;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.util.UUID;

@Entity
@Table(name = "sub_types")
public class SubType {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    private UUID userId;
    private String categoryId;
    private String subTypeId;
    private String label;
    private int sortOrder;

    protected SubType() {
    }

    public SubType(UUID userId, String categoryId, String subTypeId, String label, int sortOrder) {
        this.userId = userId;
        this.categoryId = categoryId;
        this.subTypeId = subTypeId;
        this.label = label;
        this.sortOrder = sortOrder;
    }

    public String getCategoryId() { return categoryId; }
    public String getSubTypeId() { return subTypeId; }
    public String getLabel() { return label; }
    public int getSortOrder() { return sortOrder; }
}
