import '../../data/models/badge.dart';
import '../../shared/categories.dart';

bool goalJustReached(int before, int after, int goal) => before < goal && after >= goal;

/// 웹 Home.tsx 배지 팝업 문구. 첫 기록 배지는 방금 기록한 카테고리로 문구를 만든다.
String badgeMessage(UserBadge badge, String firstCategoryId) {
  if (badge.conditionType == 'first_log') {
    final label = DrinkCategory.byId(firstCategoryId).label;
    return '처음으로 $label${_objectParticle(label)} 마셨습니다!';
  }
  if (badge.conditionType == 'streak' && badge.conditionValue == 5) {
    return '5일 연속 목표 달성에 성공하셨습니다!';
  }
  return badge.description;
}

/// 마지막 글자에 받침이 있으면 '을', 없으면 '를'.
String _objectParticle(String word) {
  final last = word.runes.last;
  const hangulStart = 0xAC00;
  const hangulEnd = 0xD7A3;
  if (last < hangulStart || last > hangulEnd) return '를';
  return (last - hangulStart) % 28 == 0 ? '를' : '을';
}
