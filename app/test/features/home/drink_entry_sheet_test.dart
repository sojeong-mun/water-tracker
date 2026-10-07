import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:water_tracker/features/home/widgets/drink_entry_sheet.dart';

import '../../support/test_app.dart';

void main() {
  late TestBackend backend;
  DrinkEntryResult? result;
  var closed = false;

  setUp(() {
    backend = TestBackend(loggedIn: true);
    result = null;
    closed = false;
  });

  Future<void> open(
    WidgetTester tester, {
    String categoryId = 'water',
    int? amountMl,
    bool editing = false,
    DateTime? loggedAt,
  }) =>
      pumpHost(tester, backend, (context) async {
        result = await showDrinkEntrySheet(
          context,
          categoryId: categoryId,
          amountMl: amountMl,
          editing: editing,
          loggedAt: loggedAt,
        );
        closed = true;
      });

  Future<void> tapKey(WidgetTester tester, String key) async {
    // enterText·ensureVisible은 프레임을 진행하지 않아 직전 입력으로 바뀐 버튼 상태가 반영되지 않는다
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('물 기록: 양과 현재 시각으로 저장한다', (tester) async {
    await open(tester);

    expect(find.byKey(const Key('entry-subtype-edit')), findsNothing);
    await tester.enterText(find.byKey(const Key('entry-amount')), '300');
    await tapKey(tester, 'entry-save');

    expect(closed, isTrue);
    expect(result!.delete, isFalse);
    expect(result!.input!.categoryId, 'water');
    expect(result!.input!.amountMl, 300);
    expect(result!.input!.loggedAt, DateTime(2026, 10, 6, 12));
    expect(result!.input!.subTypeId, isNull);
  });

  testWidgets('커피: 세부 종류·사이즈 프리셋·카페인 표시', (tester) async {
    await open(tester, categoryId: 'coffee', amountMl: 200);

    await tapKey(tester, 'entry-subtype-latte');
    await tapKey(tester, 'entry-preset-355');

    expect(find.textContaining('카페인 약 75mg'), findsOneWidget);
    await tapKey(tester, 'entry-save');

    expect(result!.input!.amountMl, 355);
    expect(result!.input!.subTypeId, 'latte');
    expect(result!.input!.subTypeLabel, '라떼');
  });

  testWidgets('카테고리를 바꾸면 세부 종류 선택을 지운다', (tester) async {
    await open(tester, categoryId: 'coffee', amountMl: 200);

    await tapKey(tester, 'entry-subtype-latte');
    await tapKey(tester, 'entry-category-tea');
    await tapKey(tester, 'entry-save');

    expect(result!.input!.categoryId, 'tea');
    expect(result!.input!.subTypeId, isNull);
  });

  testWidgets('양이 범위를 벗어나면 저장하지 않는다', (tester) async {
    await open(tester);

    await tester.enterText(find.byKey(const Key('entry-amount')), '0');
    await tapKey(tester, 'entry-save');
    expect(find.text('1~5000ml 사이로 입력해 주세요.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('entry-amount')), '5001');
    await tapKey(tester, 'entry-save');
    expect(find.text('1~5000ml 사이로 입력해 주세요.'), findsOneWidget);
    expect(closed, isFalse);
  });

  testWidgets('수정 모드는 원래 날짜를 유지하고 삭제를 확인한다', (tester) async {
    await open(tester, amountMl: 500, editing: true, loggedAt: DateTime(2026, 10, 6, 9, 30).toUtc());

    expect(find.text('09:30'), findsOneWidget);
    await tapKey(tester, 'entry-delete');
    expect(find.text('이 기록을 삭제할까요?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('entry-delete-confirm')));
    await tester.pumpAndSettle();

    expect(result!.delete, isTrue);
  });

  testWidgets('세부 종류를 추가하면 서버에 저장하고 선택지에 보인다', (tester) async {
    await open(tester, categoryId: 'coffee', amountMl: 200);

    await tapKey(tester, 'entry-subtype-edit');
    await tester.enterText(find.byKey(const Key('subtype-new')), '디카프');
    await tapKey(tester, 'subtype-add');
    await tapKey(tester, 'subtype-remove-coldbrew');
    await tapKey(tester, 'subtype-save');

    final saved = backend.subTypes.data['coffee']!;
    expect(saved.map((s) => s.label), ['아메리카노', '라떼', '디카프']);
    expect(saved.last.isDefault, isFalse);
    expect(find.text('디카프'), findsOneWidget);
    expect(find.text('콜드브루'), findsNothing);
  });
}
