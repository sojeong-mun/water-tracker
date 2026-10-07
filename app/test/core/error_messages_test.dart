import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/core/api/app_exception.dart';
import 'package:water_tracker/core/error_messages.dart';

void main() {
  ApiException api(String code, [String message = '']) =>
      ApiException(statusCode: 400, code: code, message: message);

  test('알려진 코드는 한국어 문구로 바꾼다', () {
    expect(errorMessageOf(api('INVALID_CREDENTIALS')), '이메일 또는 비밀번호가 올바르지 않아요.');
    expect(errorMessageOf(api('EMAIL_ALREADY_EXISTS')), '이미 가입된 이메일이에요. 로그인해 주세요.');
    expect(errorMessageOf(api('TOO_MANY_REQUESTS')), '요청이 너무 잦아요. 잠시 후 다시 시도해 주세요.');
  });

  test('모르는 코드는 서버 메시지를 쓴다', () {
    expect(errorMessageOf(api('SOMETHING_NEW', '서버 문구')), '서버 문구');
  });

  test('네트워크 오류 문구', () {
    expect(errorMessageOf(const NetworkException()), networkErrorMessage);
  });

  test('그 외 예외는 일반 문구', () {
    expect(errorMessageOf(StateError('x')), '알 수 없는 오류가 발생했어요.');
  });

  test('그룹 오류 코드를 문구로 바꾼다', () {
    expect(errorMessageOf(const ApiException(statusCode: 409, code: 'GROUP_FULL', message: '')),
        '그룹 인원이 가득 찼어요. (최대 10명)');
    expect(errorMessageOf(const ApiException(statusCode: 404, code: 'INVALID_INVITE_CODE', message: '')),
        '초대코드를 다시 확인해 주세요.');
  });
}
