package com.watertracker.subtype;

import com.watertracker.subtype.SubTypeDtos.SubTypeItem;
import java.util.List;
import java.util.Map;

/** 웹 src/constants/subtypes.ts의 DEFAULT_SUBTYPES와 같은 값. */
public final class DefaultSubTypes {

    public static final List<String> CATEGORIES = List.of("coffee", "tea", "drink");

    private static final Map<String, List<SubTypeItem>> DEFAULTS = Map.of(
            "coffee", List.of(
                    new SubTypeItem("americano", "아메리카노", true),
                    new SubTypeItem("latte", "라떼", true),
                    new SubTypeItem("coldbrew", "콜드브루", true)),
            "tea", List.of(
                    new SubTypeItem("green", "녹차", true),
                    new SubTypeItem("black", "홍차", true),
                    new SubTypeItem("kombucha", "콤부차", true)),
            "drink", List.of(
                    new SubTypeItem("juice", "주스", true),
                    new SubTypeItem("ade", "에이드", true),
                    new SubTypeItem("smoothie", "스무디", true)));

    private DefaultSubTypes() {
    }

    public static List<SubTypeItem> of(String categoryId) {
        return DEFAULTS.getOrDefault(categoryId, List.of());
    }

    public static boolean isDefaultId(String categoryId, String subTypeId) {
        return of(categoryId).stream().anyMatch(item -> item.id().equals(subTypeId));
    }
}
