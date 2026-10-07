import 'api/app_exception.dart';

/// 서버 ErrorCode → 사용자 문구. 웹 src/utils/authErrorMessage.ts 문구를 옮겼다.
const _messages = <String, String>{
  'INVALID_CREDENTIALS': '이메일 또는 비밀번호가 올바르지 않아요.',
  'EMAIL_ALREADY_EXISTS': '이미 가입된 이메일이에요. 로그인해 주세요.',
  'EMAIL_NOT_VERIFIED': '이메일 인증이 아직 끝나지 않았어요. 메일함을 확인해 주세요.',
  'TOO_MANY_REQUESTS': '요청이 너무 잦아요. 잠시 후 다시 시도해 주세요.',
  'INVALID_REFRESH_TOKEN': '다시 로그인해 주세요.',
  'TOKEN_EXPIRED': '다시 로그인해 주세요.',
  'UNAUTHORIZED': '다시 로그인해 주세요.',
  'INVALID_SOCIAL_TOKEN': '소셜 로그인 정보를 확인할 수 없어요. 다시 시도해 주세요.',
  'NOT_FOUND': '대상을 찾을 수 없어요. 새로고침해 주세요.',
  'VALIDATION_ERROR': '입력값을 확인해 주세요.',
  'INTERNAL_ERROR': '일시적인 오류가 발생했어요. 잠시 후 다시 시도해 주세요.',
  'NOT_GROUP_OWNER': '방장만 할 수 있어요.',
  'INVALID_INVITE_CODE': '초대코드를 다시 확인해 주세요.',
  'GROUP_FULL': '그룹 인원이 가득 찼어요. (최대 10명)',
  'GROUP_LIMIT_EXCEEDED': '그룹은 최대 3개까지 참여할 수 있어요.',
  'ALREADY_GROUP_MEMBER': '이미 참여 중인 그룹이에요.',
  'ACTIVE_CHALLENGE_EXISTS': '진행 중이거나 예정된 챌린지가 이미 있어요.',
  'CHALLENGE_NOT_JOINABLE': '이미 시작된 챌린지예요.',
};

const networkErrorMessage = '서버에 연결할 수 없어요. 인터넷 연결을 확인하고 다시 시도해 주세요.';
const _unknownErrorMessage = '알 수 없는 오류가 발생했어요.';

String errorMessageOf(Object error) => switch (error) {
      ApiException(:final code, :final message) =>
        _messages[code] ?? (message.isNotEmpty ? message : _unknownErrorMessage),
      NetworkException() => networkErrorMessage,
      _ => _unknownErrorMessage,
    };
