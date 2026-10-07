import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

final inviteSharerProvider = Provider<InviteSharer>((ref) => const SharePlusInviteSharer());

/// 위젯 테스트에서 시스템 공유 시트를 대체하기 위한 경계.
abstract interface class InviteSharer {
  Future<void> share(String text);
}

class SharePlusInviteSharer implements InviteSharer {
  const SharePlusInviteSharer();

  @override
  Future<void> share(String text) async {
    await SharePlus.instance.share(ShareParams(text: text));
  }
}
