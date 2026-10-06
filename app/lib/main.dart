import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';

void main() {
  runApp(const ProviderScope(retry: noRetry, child: WaterTrackerApp()));
}

/// 실패 화면의 "다시 시도"로 사용자가 직접 재요청한다. Riverpod 3 기본 자동 재시도는 끈다.
Duration? noRetry(int retryCount, Object error) => null;
