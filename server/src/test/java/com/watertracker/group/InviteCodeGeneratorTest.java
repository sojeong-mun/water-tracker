package com.watertracker.group;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;

class InviteCodeGeneratorTest {

    @Test
    void 헷갈리는_문자_없이_8자() {
        InviteCodeGenerator generator = new InviteCodeGenerator();
        for (int i = 0; i < 1000; i++) {
            assertThat(generator.next()).matches("[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{8}");
        }
    }
}
