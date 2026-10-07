package com.watertracker.group;

import static org.assertj.core.api.Assertions.assertThat;

import com.watertracker.common.ApiException;
import com.watertracker.common.ErrorCode;
import com.watertracker.support.GroupTestSupport;
import java.util.List;
import java.util.concurrent.Callable;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

class GroupConcurrencyTest extends GroupTestSupport {

    @Autowired
    private GroupService groupService;

    @Test
    void 동시에_참여해도_열_명을_넘지_않는다() throws Exception {
        TestUser owner = user("방장");
        CreatedGroup group = createGroup(owner, "물친구");
        for (int i = 0; i < 8; i++) {
            insertMember(group.id(), user("멤버" + i).id(), "2026-10-06T00:00:00Z");
        }
        TestUser a = user("가");
        TestUser b = user("나");
        CountDownLatch start = new CountDownLatch(1);
        Callable<String> joinA = () -> attempt(start, a, group.inviteCode());
        Callable<String> joinB = () -> attempt(start, b, group.inviteCode());

        ExecutorService pool = Executors.newFixedThreadPool(2);
        try {
            List<Future<String>> results = List.of(pool.submit(joinA), pool.submit(joinB));
            start.countDown();
            assertThat(List.of(results.get(0).get(), results.get(1).get()))
                    .containsExactlyInAnyOrder("OK", ErrorCode.GROUP_FULL.name());
        } finally {
            pool.shutdownNow();
        }
        Integer count = jdbc.queryForObject("select count(*) from group_members where group_id = ?",
                Integer.class, group.id());
        assertThat(count).isEqualTo(10);
    }

    private String attempt(CountDownLatch start, TestUser user, String code) throws InterruptedException {
        start.await();
        try {
            groupService.join(user.id(), code);
            return "OK";
        } catch (ApiException e) {
            return e.getCode().name();
        }
    }
}
