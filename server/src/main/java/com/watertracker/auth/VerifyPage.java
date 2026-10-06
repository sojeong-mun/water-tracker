package com.watertracker.auth;

final class VerifyPage {

    private VerifyPage() {
    }

    static String render(boolean success) {
        String title = success ? "인증이 완료되었습니다" : "인증에 실패했습니다";
        String body = success
                ? "앱으로 돌아가 로그인해 주세요."
                : "유효하지 않거나 만료된 링크입니다. 앱에서 인증 메일을 다시 요청해 주세요.";
        return """
                <!doctype html>
                <html lang="ko">
                <head>
                <meta charset="utf-8">
                <meta name="viewport" content="width=device-width, initial-scale=1">
                <title>water-tracker 이메일 인증</title>
                <style>
                  body { font-family: 'Noto Sans KR', sans-serif; margin: 0; padding: 48px 16px; background: #f5f7fc; color: #1c2340; text-align: center; }
                  h1 { color: #334eac; font-size: 22px; }
                  p { font-size: 15px; line-height: 1.6; }
                </style>
                </head>
                <body>
                <h1>%s</h1>
                <p>%s</p>
                </body>
                </html>
                """.formatted(title, body);
    }
}
