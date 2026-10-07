import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/core/theme.dart';

import 'support/test_app.dart';

void main() {
  testWidgets('앱이 웹 주 색 테마로 뜬다', (tester) async {
    await pumpTestApp(tester, TestBackend());

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.theme!.colorScheme.primary, AppColors.accent);
    expect(app.theme!.useMaterial3, isTrue);
    expect(app.title, '마셔야지');
  });
}
