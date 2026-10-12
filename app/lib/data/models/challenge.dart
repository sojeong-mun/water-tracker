enum ChallengeStatus { upcoming, active, ended }

class ChallengeSummary {
  const ChallengeSummary({
    required this.id,
    required this.title,
    required this.betText,
    required this.startDate,
    required this.endDate,
    required this.targetDays,
    required this.status,
    required this.participantCount,
    required this.joined,
    this.myAchievedDays,
  });

  factory ChallengeSummary.fromJson(Map<String, dynamic> json) => ChallengeSummary(
        id: json['id'] as String,
        title: json['title'] as String,
        betText: json['betText'] as String,
        startDate: json['startDate'] as String,
        endDate: json['endDate'] as String,
        targetDays: json['targetDays'] as int,
        status: ChallengeStatus.values.byName(json['status'] as String),
        participantCount: json['participantCount'] as int,
        joined: json['joined'] as bool,
        myAchievedDays: json['myAchievedDays'] as int?,
      );

  final String id;
  final String title;
  final String betText;
  final String startDate;
  final String endDate;
  final int targetDays;
  final ChallengeStatus status;
  final int participantCount;
  final bool joined;

  /// 참여 중이고 시작된 챌린지에서만 값이 있다.
  final int? myAchievedDays;
}

class ChallengeParticipant {
  const ChallengeParticipant({
    required this.userId,
    required this.nickname,
    required this.rank,
    required this.achievedDays,
    required this.success,
    required this.me,
  });

  factory ChallengeParticipant.fromJson(Map<String, dynamic> json) => ChallengeParticipant(
        userId: json['userId'] as String,
        nickname: json['nickname'] as String,
        rank: json['rank'] as int,
        achievedDays: json['achievedDays'] as int,
        success: json['success'] as bool,
        me: json['me'] as bool,
      );

  final String userId;
  final String nickname;
  final int rank;
  final int achievedDays;
  final bool success;
  final bool me;
}

class ChallengeDetail {
  const ChallengeDetail({
    required this.id,
    required this.groupId,
    required this.title,
    required this.betText,
    required this.startDate,
    required this.endDate,
    required this.targetDays,
    required this.status,
    required this.joined,
    required this.owner,
    required this.participants,
  });

  factory ChallengeDetail.fromJson(Map<String, dynamic> json) => ChallengeDetail(
        id: json['id'] as String,
        groupId: json['groupId'] as String,
        title: json['title'] as String,
        betText: json['betText'] as String,
        startDate: json['startDate'] as String,
        endDate: json['endDate'] as String,
        targetDays: json['targetDays'] as int,
        status: ChallengeStatus.values.byName(json['status'] as String),
        joined: json['joined'] as bool,
        owner: json['owner'] as bool,
        participants: [
          for (final p in json['participants'] as List) ChallengeParticipant.fromJson(p as Map<String, dynamic>),
        ],
      );

  final String id;
  final String groupId;
  final String title;
  final String betText;
  final String startDate;
  final String endDate;
  final int targetDays;
  final ChallengeStatus status;
  final bool joined;

  /// 내가 그룹 방장인지. 예정 챌린지 삭제 버튼 노출에 쓴다.
  final bool owner;
  final List<ChallengeParticipant> participants;
}

class ChallengeInput {
  const ChallengeInput({
    required this.title,
    required this.betText,
    required this.startDate,
    required this.endDate,
    required this.targetDays,
  });

  final String title;
  final String betText;
  final String startDate;
  final String endDate;
  final int targetDays;

  Map<String, dynamic> toJson() => {
        'title': title,
        'betText': betText,
        'startDate': startDate,
        'endDate': endDate,
        'targetDays': targetDays,
      };
}
