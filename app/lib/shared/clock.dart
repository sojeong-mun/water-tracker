import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "지금"을 테스트에서 고정하기 위한 provider.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
