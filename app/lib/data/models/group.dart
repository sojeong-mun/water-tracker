class GroupSummary {
  const GroupSummary({
    required this.id,
    required this.name,
    required this.memberCount,
    required this.achievedTodayCount,
    required this.owner,
  });

  factory GroupSummary.fromJson(Map<String, dynamic> json) => GroupSummary(
        id: json['id'] as String,
        name: json['name'] as String,
        memberCount: json['memberCount'] as int,
        achievedTodayCount: json['achievedTodayCount'] as int,
        owner: json['owner'] as bool,
      );

  final String id;
  final String name;
  final int memberCount;
  final int achievedTodayCount;
  final bool owner;
}

class MemberToday {
  const MemberToday({
    required this.userId,
    required this.nickname,
    required this.totalMl,
    required this.goalMl,
    required this.ratePercent,
    required this.streak,
    required this.owner,
    required this.me,
  });

  factory MemberToday.fromJson(Map<String, dynamic> json) => MemberToday(
        userId: json['userId'] as String,
        nickname: json['nickname'] as String,
        totalMl: (json['totalMl'] as num).toInt(),
        goalMl: json['goalMl'] as int,
        ratePercent: json['ratePercent'] as int,
        streak: json['streak'] as int,
        owner: json['owner'] as bool,
        me: json['me'] as bool,
      );

  final String userId;
  final String nickname;
  final int totalMl;

  /// 그룹 판정 목표(그날 스냅샷, 최소 1,000ml). 개인 목표와 다를 수 있다.
  final int goalMl;
  final int ratePercent;
  final int streak;
  final bool owner;
  final bool me;
}

class GroupDetail {
  const GroupDetail({
    required this.id,
    required this.name,
    required this.inviteCode,
    required this.owner,
    required this.date,
    required this.members,
  });

  factory GroupDetail.fromJson(Map<String, dynamic> json) => GroupDetail(
        id: json['id'] as String,
        name: json['name'] as String,
        inviteCode: json['inviteCode'] as String,
        owner: json['owner'] as bool,
        date: json['date'] as String,
        members: [
          for (final m in json['members'] as List) MemberToday.fromJson(m as Map<String, dynamic>),
        ],
      );

  final String id;
  final String name;
  final String inviteCode;
  final bool owner;

  /// 서버 기준(KST) 오늘 'yyyy-MM-dd'.
  final String date;

  /// 가입순.
  final List<MemberToday> members;
}

enum RankingWeek {
  thisWeek('this'),
  lastWeek('last');

  const RankingWeek(this.query);

  final String query;
}

class RankingEntry {
  const RankingEntry({
    required this.userId,
    required this.nickname,
    required this.rank,
    required this.achievedDays,
    required this.avgRatePercent,
    required this.me,
  });

  factory RankingEntry.fromJson(Map<String, dynamic> json) => RankingEntry(
        userId: json['userId'] as String,
        nickname: json['nickname'] as String,
        rank: json['rank'] as int,
        achievedDays: json['achievedDays'] as int,
        avgRatePercent: json['avgRatePercent'] as int,
        me: json['me'] as bool,
      );

  final String userId;
  final String nickname;
  final int rank;
  final int achievedDays;
  final int avgRatePercent;
  final bool me;
}

class Ranking {
  const Ranking({required this.weekStart, required this.weekEnd, required this.entries});

  factory Ranking.fromJson(Map<String, dynamic> json) => Ranking(
        weekStart: json['weekStart'] as String,
        weekEnd: json['weekEnd'] as String,
        entries: [
          for (final e in json['entries'] as List) RankingEntry.fromJson(e as Map<String, dynamic>),
        ],
      );

  final String weekStart;
  final String weekEnd;
  final List<RankingEntry> entries;
}
