import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/assets/assets_screen.dart';
import '../../features/auth/create_password_screen.dart';
import '../../features/auth/email_code_screen.dart';
import '../../features/auth/gate_screens.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/auth/two_factor_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/home/home_shell.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/reports/reports_screen.dart';
import '../../features/transactions/transactions_screen.dart';
import '../providers/session_provider.dart';
import '../widgets/motion.dart';

const _signedOutPaths = {'/login', '/register', '/email-code'};

/// The session alone decides which part of the app is reachable.
final routerProvider = Provider<GoRouter>((ref) {
  final changes = ValueNotifier(0);
  ref.listen(sessionProvider.select((s) => (s.status, s.user?.hasPassword)),
      (_, __) => changes.value++);
  ref.onDispose(changes.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: changes,
    redirect: (context, state) {
      final path = state.matchedLocation;
      final session = ref.read(sessionProvider);
      switch (session.status) {
        case SessionStatus.loading:
        case SessionStatus.offline:
          return path == '/splash' ? null : '/splash';
        case SessionStatus.signedOut:
          return _signedOutPaths.contains(path) ? null : '/login';
        case SessionStatus.secondFactor:
          return path == '/two-factor' ? null : '/two-factor';
        case SessionStatus.signedIn:
          if (session.user?.hasPassword == false) {
            return path == '/create-password' ? null : '/create-password';
          }
          return _signedOutPaths.contains(path) ||
                  path == '/splash' ||
                  path == '/two-factor' ||
                  path == '/create-password'
              ? '/home'
              : null;
      }
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),
      GoRoute(
          path: '/email-code',
          builder: (_, state) => EmailCodeScreen(
              email: state.extra is String ? state.extra! as String : '')),
      GoRoute(path: '/two-factor', builder: (_, __) => const TwoFactorScreen()),
      GoRoute(
          path: '/create-password',
          builder: (_, __) => const CreatePasswordScreen()),
      StatefulShellRoute(
        navigatorContainerBuilder: (_, shell, children) =>
            TabStage(index: shell.currentIndex, children: children),
        builder: (_, __, shell) => HomeShell(shell),
        branches: [
          for (final (path, screen) in const [
            ('/home', HomeScreen()),
            ('/transactions', TransactionsScreen()),
            ('/reports', ReportsScreen()),
            ('/assets', AssetsScreen()),
            ('/account', ProfileScreen()),
          ])
            StatefulShellBranch(
                routes: [GoRoute(path: path, builder: (_, __) => screen)]),
        ],
      ),
    ],
  );
});
