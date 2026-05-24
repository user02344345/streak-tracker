import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../state/auth_provider.dart';
import '../ui/auth/login_screen.dart';
import '../ui/auth/signup_screen.dart';
import '../ui/goal/goal_detail_screen.dart';
import '../ui/goal/goal_form_screen.dart';
import '../ui/home/home_screen.dart';
import '../ui/onboarding/onboarding_screen.dart';
import '../ui/settings/account_screen.dart';
import '../ui/settings/notifications_screen.dart';
import '../ui/settings/settings_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authStateProvider);
  final isSignedIn = auth.asData?.value != null;

  return GoRouter(
    initialLocation: '/',
    refreshListenable: GoRouterRefreshStream(ref),
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final atAuth = loc == '/login' || loc == '/signup';
      if (!isSignedIn && !atAuth) return '/login';
      if (isSignedIn && atAuth) return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/signup', builder: (_, __) => const SignupScreen()),
      GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: '/', builder: (_, __) => const HomeScreen()),
      GoRoute(
        path: '/goals/new',
        builder: (_, __) => const GoalFormScreen(),
      ),
      GoRoute(
        path: '/goals/:id/edit',
        builder: (_, s) => GoalFormScreen(goalId: s.pathParameters['id']),
      ),
      GoRoute(
        path: '/goals/:id',
        builder: (_, s) => GoalDetailScreen(goalId: s.pathParameters['id']!),
      ),
      GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
      GoRoute(path: '/settings/account', builder: (_, __) => const AccountScreen()),
      GoRoute(
          path: '/settings/notifications',
          builder: (_, __) => const NotificationsScreen()),
    ],
  );
});

/// Bridges Riverpod auth state into go_router's refresh mechanism.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(this._ref) {
    _ref.listen(authStateProvider, (_, __) => notifyListeners());
  }
  final Ref _ref;
}
