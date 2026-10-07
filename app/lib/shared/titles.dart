/// 웹 src/constants/titles.ts. 배지를 추가하면 구간도 함께 조정해야 한다.
const _titleTiers = <(int, String)>[
  (6, '수분 마스터'),
  (5, '프로 마심이'),
  (3, '열심 마심이'),
  (1, '초보 마심이'),
  (0, '물 새내기'),
];

String titleFor(int earnedBadges) {
  for (final (minBadges, label) in _titleTiers) {
    if (earnedBadges >= minBadges) return label;
  }
  return _titleTiers.last.$2;
}
