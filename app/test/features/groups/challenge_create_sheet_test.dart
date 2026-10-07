import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/core/api/app_exception.dart';
import 'package:water_tracker/features/groups/group_providers.dart';
import 'package:water_tracker/features/groups/widgets/challenge_create_sheet.dart';

import '../../support/test_app.dart';

void main() {
  late TestBackend backend;

  setUp(() => backend = TestBackend(loggedIn: true));

  Future<void> open(WidgetTester tester) =>
      pumpHost(tester, backend, (context) => showChallengeCreateSheet(context, 'g-1'));

  Future<void> type(WidgetTester tester, String key, String text) async {
    await tester.enterText(find.byKey(Key(key)), text);
    await tester.pumpAndSettle();
  }

  Future<void> submit(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const Key('challenge-submit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('challenge-submit')));
    await tester.pumpAndSettle();
  }

  testWidgets('기본값은 내일 시작 7일 중 5일', (tester) async {
    await open(tester);
    await type(tester, 'challenge-title', ' 7일 챌린지 ');
    await type(tester, 'challenge-bet', '진 사람 커피');

    await submit(tester);

    final input = backend.challenges.inputs.single;
    expect(input.title, '7일 챌린지');
    expect(input.betText, '진 사람 커피');
    expect(input.startDate, '2026-10-07');
    expect(input.endDate, '2026-10-13');
    expect(input.targetDays, 5);
    expect(find.byKey(const Key('challenge-submit')), findsNothing);
  });

  testWidgets('목표 일수가 기간보다 길면 막는다', (tester) async {
    await open(tester);
    await type(tester, 'challenge-title', '짧은 챌린지');
    await type(tester, 'challenge-days', '3');
    await type(tester, 'challenge-target', '4');

    await submit(tester);

    expect(find.text('목표 일수는 1일부터 기간 이내로 입력해 주세요.'), findsOneWidget);
    expect(backend.challenges.inputs, isEmpty);
  });

  testWidgets('제목이 비면 막는다', (tester) async {
    await open(tester);

    await submit(tester);

    expect(find.text('제목은 1~20자로 입력해 주세요.'), findsOneWidget);
  });

  testWidgets('서버 오류는 시트에 문구로 보여 주고 닫지 않는다', (tester) async {
    backend.challenges.error = const ApiException(statusCode: 409, code: 'ACTIVE_CHALLENGE_EXISTS', message: '');
    await open(tester);
    await type(tester, 'challenge-title', '7일 챌린지');

    await submit(tester);

    expect(find.text('진행 중이거나 예정된 챌린지가 이미 있어요.'), findsOneWidget);
    expect(find.byKey(const Key('challenge-submit')), findsOneWidget);
  });

  testWidgets('생성 중 시트를 닫아도 챌린지 목록은 갱신된다', (tester) async {
    final gate = backend.challenges.createGate = Completer<void>();
    await open(tester);
    final container = ProviderScope.containerOf(tester.element(find.text('open')));
    final sub = container.listen(challengesProvider('g-1'), (_, __) {});
    addTearDown(sub.close);
    await container.read(challengesProvider('g-1').future);
    await type(tester, 'challenge-title', '7일 챌린지');

    await tester.ensureVisible(find.byKey(const Key('challenge-submit')));
    await tester.tap(find.byKey(const Key('challenge-submit')));
    await tester.pump();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('challenge-submit')), findsNothing);

    gate.complete();
    await tester.pumpAndSettle();

    expect(container.read(challengesProvider('g-1')).value?.map((c) => c.title), ['7일 챌린지']);
  });
}
