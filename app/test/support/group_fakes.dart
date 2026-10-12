import 'dart:async';

import 'package:water_tracker/core/api/app_exception.dart';
import 'package:water_tracker/data/models/challenge.dart';
import 'package:water_tracker/data/models/group.dart';
import 'package:water_tracker/data/repositories/challenge_repository.dart';
import 'package:water_tracker/data/repositories/group_repository.dart';
import 'package:water_tracker/features/groups/invite_sharer.dart';

MemberToday sampleMember(
  String userId,
  String nickname, {
  int totalMl = 0,
  int goalMl = 2000,
  int ratePercent = 0,
  int streak = 0,
  bool owner = false,
  bool me = false,
}) =>
    MemberToday(
      userId: userId,
      nickname: nickname,
      totalMl: totalMl,
      goalMl: goalMl,
      ratePercent: ratePercent,
      streak: streak,
      owner: owner,
      me: me,
    );

GroupDetail sampleGroupDetail({
  String id = 'g-1',
  String name = '물친구',
  String inviteCode = 'ABCD2345',
  bool owner = true,
  List<MemberToday>? members,
}) =>
    GroupDetail(
      id: id,
      name: name,
      inviteCode: inviteCode,
      owner: owner,
      date: '2026-10-06',
      members: members ?? [sampleMember('u-me', '물요정', owner: owner, me: true)],
    );

GroupDetail _copy(GroupDetail d, {String? name, String? inviteCode, List<MemberToday>? members}) => GroupDetail(
      id: d.id,
      name: name ?? d.name,
      inviteCode: inviteCode ?? d.inviteCode,
      owner: d.owner,
      date: d.date,
      members: members ?? d.members,
    );

ChallengeSummary sampleChallenge({
  String id = 'c-1',
  String title = '7일 챌린지',
  String betText = '진 사람 커피',
  ChallengeStatus status = ChallengeStatus.upcoming,
  int participantCount = 0,
  bool joined = false,
  int? myAchievedDays,
}) =>
    ChallengeSummary(
      id: id,
      title: title,
      betText: betText,
      startDate: '2026-10-07',
      endDate: '2026-10-13',
      targetDays: 5,
      status: status,
      participantCount: participantCount,
      joined: joined,
      myAchievedDays: myAchievedDays,
    );

ChallengeDetail sampleChallengeDetail({
  String id = 'c-1',
  ChallengeStatus status = ChallengeStatus.upcoming,
  bool joined = false,
  bool owner = true,
  List<ChallengeParticipant> participants = const [],
}) =>
    ChallengeDetail(
      id: id,
      groupId: 'g-1',
      title: '7일 챌린지',
      betText: '진 사람 커피',
      startDate: '2026-10-07',
      endDate: '2026-10-13',
      targetDays: 5,
      status: status,
      joined: joined,
      owner: owner,
      participants: participants,
    );

class FakeGroupRepository implements GroupRepository {
  final details = <String, GroupDetail>{};
  final rankings = <String, Ranking>{};
  final calls = <String>[];
  Object? error;
  int detailCalls = 0;
  Completer<void>? createGate;
  var _seq = 0;

  void put(GroupDetail detail) => details[detail.id] = detail;

  GroupSummary _summaryOf(GroupDetail d) => GroupSummary(
        id: d.id,
        name: d.name,
        memberCount: d.members.length,
        achievedTodayCount: d.members.where((m) => m.ratePercent >= 100).length,
        owner: d.owner,
      );

  @override
  Future<List<GroupSummary>> list() async {
    if (error != null) throw error!;
    return details.values.map(_summaryOf).toList();
  }

  @override
  Future<GroupDetail> create(String name) async {
    calls.add('create:$name');
    await createGate?.future;
    if (error != null) throw error!;
    final detail = sampleGroupDetail(id: 'g-new-${_seq++}', name: name);
    put(detail);
    return detail;
  }

  @override
  Future<GroupDetail> join(String inviteCode) async {
    calls.add('join:$inviteCode');
    if (error != null) throw error!;
    final detail = sampleGroupDetail(id: 'g-joined-${_seq++}', name: '참여한 그룹', owner: false);
    put(detail);
    return detail;
  }

  @override
  Future<GroupDetail> detail(String id) async {
    detailCalls++;
    if (error != null) throw error!;
    return details[id] ?? (throw const ApiException(statusCode: 404, code: 'NOT_FOUND', message: ''));
  }

  @override
  Future<GroupDetail> rename(String id, String name) async {
    calls.add('rename:$id:$name');
    final renamed = _copy(details[id]!, name: name);
    put(renamed);
    return renamed;
  }

  @override
  Future<void> delete(String id) async {
    calls.add('delete:$id');
    details.remove(id);
  }

  @override
  Future<String> regenerateCode(String id) async {
    calls.add('regenerate:$id');
    put(_copy(details[id]!, inviteCode: 'NEWC0DE2'));
    return 'NEWC0DE2';
  }

  @override
  Future<void> leave(String id) async {
    calls.add('leave:$id');
    details.remove(id);
  }

  @override
  Future<void> kick(String id, String userId) async {
    calls.add('kick:$id:$userId');
    final d = details[id]!;
    put(_copy(d, members: d.members.where((m) => m.userId != userId).toList()));
  }

  @override
  Future<Ranking> ranking(String id, RankingWeek week) async {
    calls.add('ranking:$id:${week.query}');
    return rankings['$id:${week.query}'] ??
        const Ranking(weekStart: '2026-10-05', weekEnd: '2026-10-11', entries: []);
  }
}

class FakeChallengeRepository implements ChallengeRepository {
  final byGroup = <String, List<ChallengeSummary>>{};
  final details = <String, ChallengeDetail>{};
  final calls = <String>[];
  final inputs = <ChallengeInput>[];
  Object? error;
  Completer<void>? joinGate;
  Completer<void>? createGate;

  @override
  Future<List<ChallengeSummary>> list(String groupId) async {
    if (error != null) throw error!;
    return byGroup[groupId] ?? const [];
  }

  @override
  Future<ChallengeSummary> create(String groupId, ChallengeInput input) async {
    calls.add('create:$groupId');
    inputs.add(input);
    await createGate?.future;
    if (error != null) throw error!;
    final created = ChallengeSummary(
      id: 'c-new',
      title: input.title,
      betText: input.betText,
      startDate: input.startDate,
      endDate: input.endDate,
      targetDays: input.targetDays,
      status: ChallengeStatus.upcoming,
      participantCount: 0,
      joined: false,
    );
    byGroup[groupId] = [created, ...?byGroup[groupId]];
    return created;
  }

  @override
  Future<ChallengeDetail> detail(String id) async {
    if (error != null) throw error!;
    return details[id]!;
  }

  @override
  Future<void> delete(String id) async {
    calls.add('delete:$id');
    byGroup.updateAll((_, list) => list.where((c) => c.id != id).toList());
  }

  @override
  Future<void> join(String id) async {
    calls.add('join:$id');
    await joinGate?.future;
    if (error != null) throw error!;
  }

  @override
  Future<void> cancel(String id) async => calls.add('cancel:$id');
}

class FakeInviteSharer implements InviteSharer {
  final shared = <String>[];

  @override
  Future<void> share(String text) async => shared.add(text);
}
