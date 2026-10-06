package com.watertracker.auth;

import com.watertracker.common.AppProperties;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.stereotype.Component;

@Component
public class SmtpVerificationMailer implements VerificationMailer {

    private final JavaMailSender mailSender;
    private final AppProperties props;

    public SmtpVerificationMailer(JavaMailSender mailSender, AppProperties props) {
        this.mailSender = mailSender;
        this.props = props;
    }

    @Override
    public void sendVerification(String to, String verifyLink) {
        SimpleMailMessage message = new SimpleMailMessage();
        message.setFrom(props.mailFrom());
        message.setTo(to);
        message.setSubject("[water-tracker] 이메일 인증을 완료해 주세요");
        message.setText("""
                water-tracker 가입을 환영합니다.

                아래 링크를 눌러 이메일 인증을 완료해 주세요. 링크는 24시간 동안 유효합니다.

                %s

                본인이 요청하지 않았다면 이 메일을 무시해 주세요.
                """.formatted(verifyLink));
        mailSender.send(message);
    }
}
