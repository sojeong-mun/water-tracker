package com.watertracker.support;

import com.watertracker.auth.VerificationMailer;
import java.util.List;
import java.util.concurrent.CopyOnWriteArrayList;

public class FakeVerificationMailer implements VerificationMailer {

    public record Sent(String to, String link) {
    }

    private final List<Sent> sent = new CopyOnWriteArrayList<>();

    @Override
    public void sendVerification(String to, String verifyLink) {
        sent.add(new Sent(to, verifyLink));
    }

    public List<Sent> sent() {
        return List.copyOf(sent);
    }

    public String lastToken() {
        String link = sent.get(sent.size() - 1).link();
        return link.substring(link.indexOf("token=") + "token=".length());
    }

    public void clear() {
        sent.clear();
    }
}
