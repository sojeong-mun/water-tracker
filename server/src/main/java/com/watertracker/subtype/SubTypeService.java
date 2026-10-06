package com.watertracker.subtype;

import com.watertracker.common.ApiException;
import com.watertracker.common.ErrorCode;
import com.watertracker.subtype.SubTypeDtos.SubTypeInput;
import com.watertracker.subtype.SubTypeDtos.SubTypeItem;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import java.util.stream.IntStream;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class SubTypeService {

    private final SubTypeRepository subTypes;
    private final SubTypeCustomizationRepository customizations;

    public SubTypeService(SubTypeRepository subTypes, SubTypeCustomizationRepository customizations) {
        this.subTypes = subTypes;
        this.customizations = customizations;
    }

    @Transactional(readOnly = true)
    public Map<String, List<SubTypeItem>> getAll(UUID userId) {
        Set<String> customized = customizations.findByUserId(userId).stream()
                .map(SubTypeCustomization::getCategoryId)
                .collect(Collectors.toSet());
        Map<String, List<SubType>> stored = subTypes.findByUserIdOrderBySortOrderAsc(userId).stream()
                .collect(Collectors.groupingBy(SubType::getCategoryId));

        Map<String, List<SubTypeItem>> result = new LinkedHashMap<>();
        for (String category : DefaultSubTypes.CATEGORIES) {
            result.put(category, customized.contains(category)
                    ? stored.getOrDefault(category, List.of()).stream().map(s -> toItem(category, s)).toList()
                    : DefaultSubTypes.of(category));
        }
        return result;
    }

    @Transactional
    public List<SubTypeItem> replace(UUID userId, String categoryId, List<SubTypeInput> items) {
        if (!DefaultSubTypes.CATEGORIES.contains(categoryId)) {
            throw new ApiException(ErrorCode.VALIDATION_ERROR);
        }
        Set<String> ids = new HashSet<>();
        for (SubTypeInput item : items) {
            if (!ids.add(item.id().trim())) {
                throw new ApiException(ErrorCode.VALIDATION_ERROR);
            }
        }

        subTypes.deleteCategory(userId, categoryId);
        List<SubType> saved = subTypes.saveAll(IntStream.range(0, items.size())
                .mapToObj(i -> new SubType(userId, categoryId, items.get(i).id().trim(), items.get(i).label().trim(), i))
                .toList());
        if (!customizations.existsByUserIdAndCategoryId(userId, categoryId)) {
            customizations.save(new SubTypeCustomization(userId, categoryId));
        }
        return saved.stream().map(s -> toItem(categoryId, s)).toList();
    }

    private static SubTypeItem toItem(String categoryId, SubType s) {
        return new SubTypeItem(s.getSubTypeId(), s.getLabel(), DefaultSubTypes.isDefaultId(categoryId, s.getSubTypeId()));
    }
}
