import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/auth_controller.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/signup_screen.dart';
import '../features/auth/screens/splash_screen.dart';
import '../features/auth/screens/verify_pending_screen.dart';
import '../features/groups/challenge_detail_screen.dart';
import '../features/groups/group_detail_screen.dart';
import '../features/groups/group_settings_screen.dart';
import '../features/groups/groups_screen.dart';
import '../features/home/home_screen.dart';
import '../features/my/my_screen.dart';
import '../features/report/report_screen.dart';
import '../features/shell/app_shell.dart';

const _publicPaths = {'/login', '/signup', '/verify-pending'};

String? redirectFor(AuthStatus status, String location) {
  switch (status) {
    case AuthStatus.unknown:
      return location == '/splash' ? null : '/splash';
    case AuthStatus.unauthenticated:
      return _publicPaths.contains(location) ? null : '/login';
    case AuthStatus.authenticated:
      return location == '/splash' || _publicPaths.contains(location) ? '/' : null;
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final status = ValueNotifier<AuthStatus>(ref.read(authControllerProvider));
  ref.listen(authControllerProvider, (_, next) => status.value = next);
  ref.onDispose(status.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: status,
    redirect: (context, state) => redirectFor(status.value, state.matchedLocation),
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/signup', builder: (_, _) => const SignupScreen()),
      GoRoute(
        path: '/verify-pending',
        builder: (_, state) => VerifyPendingScreen(email: state.extra as String?),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, navigationShell) => AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/', builder: (_, _) => const HomeScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/report', builder: (_, _) => const ReportScreen())]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/groups',
              builder: (_, _) => const GroupsScreen(),
              routes: [
                GoRoute(
                  path: ':groupId',
                  builder: (_, state) => GroupDetailScreen(groupId: state.pathParameters['groupId']!),
                  routes: [
                    GoRoute(
                      path: 'settings',
                      builder: (_, state) => GroupSettingsScreen(groupId: state.pathParameters['groupId']!),
                    ),
                    GoRoute(
                      path: 'challenges/:challengeId',
                      builder: (_, state) => ChallengeDetailScreen(
                        groupId: state.pathParameters['groupId']!,
                        challengeId: state.pathParameters['challengeId']!,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [GoRoute(path: '/my', builder: (_, _) => const MyScreen())]),
        ],
      ),
    ],
  );
});
