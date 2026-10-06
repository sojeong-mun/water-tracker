package com.watertracker.subtype;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.watertracker.support.IntegrationTest;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;

class SubTypeApiTest extends IntegrationTest {

    private TestUser user;

    @BeforeEach
    void setUp() {
        user = createVerifiedUser("st@test.com");
    }

    private ResultActions replace(String category, String body) throws Exception {
        return mvc.perform(put("/api/v1/me/sub-types/" + category).header("Authorization", bearer(user))
                .contentType(MediaType.APPLICATION_JSON).content(body));
    }

    private ResultActions getAll() throws Exception {
        return mvc.perform(get("/api/v1/me/sub-types").header("Authorization", bearer(user)));
    }

    @Test
    void 저장값이_없으면_웹과_같은_기본값을_준다() throws Exception {
        getAll()
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.coffee.length()").value(3))
                .andExpect(jsonPath("$.coffee[0].id").value("americano"))
                .andExpect(jsonPath("$.coffee[0].label").value("아메리카노"))
                .andExpect(jsonPath("$.coffee[0].isDefault").value(true))
                .andExpect(jsonPath("$.tea[2].id").value("kombucha"))
                .andExpect(jsonPath("$.drink[1].id").value("ade"))
                .andExpect(jsonPath("$.water").doesNotExist());
    }

    @Test
    void 목록을_교체하면_순서와_기본값_여부를_유지한다() throws Exception {
        replace("coffee", """
                {"items":[{"id":"custom-1","label":" 디카프 "},{"id":"americano","label":"아메리카노"}]}
                """)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(2));

        getAll()
                .andExpect(jsonPath("$.coffee[0].id").value("custom-1"))
                .andExpect(jsonPath("$.coffee[0].label").value("디카프"))
                .andExpect(jsonPath("$.coffee[0].isDefault").value(false))
                .andExpect(jsonPath("$.coffee[1].isDefault").value(true))
                .andExpect(jsonPath("$.tea.length()").value(3));
    }

    @Test
    void 빈_목록으로_교체하면_기본값으로_돌아가지_않는다() throws Exception {
        replace("tea", "{\"items\":[]}").andExpect(status().isOk());

        getAll().andExpect(jsonPath("$.tea.length()").value(0));
    }

    @Test
    void 잘못된_입력은_400() throws Exception {
        replace("water", "{\"items\":[]}").andExpect(status().isBadRequest());
        replace("coffee", "{\"items\":[{\"id\":\"a\",\"label\":\"열세글자를넘는라벨입니다요\"}]}")
                .andExpect(status().isBadRequest());
        replace("coffee", "{\"items\":[{\"id\":\"a\",\"label\":\"가\"},{\"id\":\"a\",\"label\":\"나\"}]}")
                .andExpect(status().isBadRequest());
        replace("coffee", "{\"items\":[{\"id\":\"a\",\"label\":\"   \"}]}").andExpect(status().isBadRequest());
        replace("coffee", "{\"items\":[null]}").andExpect(status().isBadRequest());
    }
}
