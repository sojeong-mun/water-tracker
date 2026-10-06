import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/app.dart';
import 'package:water_tracker/core/theme.dart';

void main() {
  testWidgets('앱이 웹 주 색 테마로 뜬다', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: WaterTrackerApp()));

    expect(find.text('마셔야지'), findsOneWidget);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.theme!.colorScheme.primary, AppColors.accent);
    expect(app.theme!.useMaterial3, isTrue);
  });
}
