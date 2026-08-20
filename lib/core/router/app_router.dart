import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/activity_logging/presentation/screens/activity_log_screen.dart';
import '../../features/anti_theft/presentation/screens/anti_theft_screen.dart';
import '../../features/app_lock/presentation/screens/app_lock_list_screen.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/auth/presentation/screens/pin_setup_screen.dart';
import '../../features/auth/presentation/screens/unlock_screen.dart';
import '../../features/backup_recovery/presentation/screens/backup_recovery_screen.dart';
import '../../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../../features/dpc/presentation/screens/dpc_screen.dart';
import '../../features/file_protection/presentation/screens/file_protection_screen.dart';
import '../../features/notification_privacy/presentation/screens/notification_privacy_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/onboarding/presentation/screens/permission_onboarding_screen.dart';
import '../../features/onboarding/presentation/screens/welcome_screen.dart';
import '../../features/policy/presentation/screens/policy_screen.dart';
import '../../features/session/presentation/providers/session_provider.dart';
import '../../features/session/domain/entities/session.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/auth/domain/entities/auth_state.dart';
import '../layout/adaptive_scaffold.dart';

class GoRouterRefreshNotifier extends ChangeNotifier {
  GoRouterRefreshNotifier(Ref ref) {
    ref.listen<AsyncValue<AuthState>>(authStateProvider, (_, __) => notifyListeners());
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = GoRouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  ref.listen<AppSession?>(sessionProvider, (previous, next) {
    if (previous != null && next == null) {
      ref.read(authStateProvider.notifier).lock();
    }
  });

  return GoRouter(
    initialLocation: '/onboarding',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authAsync = ref.read(authStateProvider);
      final authState = authAsync.value;
      final location = state.matchedLocation;

      final onboardingFlow = location == '/onboarding' ||
          location == '/welcome' ||
          location == '/pin-setup' ||
          location == '/permissions';

      if (authAsync.isLoading || authState == null) return null;

      if (!authState.onboardingCompleted) {
        return location == '/onboarding' ? null : '/onboarding';
      }

      if (!authState.pinConfigured) {
        return onboardingFlow ? null : '/pin-setup';
      }

      final trusted = authState.trustLevel == TrustLevel.trusted;
      if (!trusted && !onboardingFlow) return '/unlock';
      if (trusted && (location == '/unlock' || location == '/pin-setup')) return '/dashboard';
      return null;
    },
    routes: [
      // Full-screen routes (no persistent nav)
      GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: '/welcome', builder: (_, __) => const WelcomeScreen()),
      GoRoute(path: '/unlock', builder: (_, __) => const UnlockScreen()),
      GoRoute(path: '/pin-setup', builder: (_, __) => const PinSetupScreen()),
      GoRoute(path: '/permissions', builder: (_, __) => const PermissionOnboardingScreen()),

      // Shell route — persistent adaptive navigation
      StatefulShellRoute.indexedStack(
        builder: (_, __, navigationShell) => AdaptiveScaffold(
          navigationShell: navigationShell,
          child: navigationShell,
        ),
        branches: [
          // Branch 0: Dashboard
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/dashboard', builder: (_, __) => const DashboardScreen()),
            ],
          ),

          // Branch 1: App Lock
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/app-lock', builder: (_, __) => const AppLockListScreen()),
            ],
          ),

          // Branch 2: Security (anti-theft events, DPC, policy engine)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/anti-theft',
                builder: (_, __) => const AntiTheftScreen(),
                routes: [
                  GoRoute(path: 'policy', builder: (_, __) => const PolicyScreen()),
                  GoRoute(path: 'dpc', builder: (_, __) => const DpcScreen()),
                ],
              ),
            ],
          ),

          // Branch 3: Settings (auth toggles, privacy, logging, backup)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (_, __) => const SettingsScreen(),
                routes: [
                  GoRoute(
                    path: 'notification-privacy',
                    builder: (_, __) => const NotificationPrivacyScreen(),
                  ),
                  GoRoute(
                    path: 'file-protection',
                    builder: (_, __) => const FileProtectionScreen(),
                  ),
                  GoRoute(
                    path: 'activity-log',
                    builder: (_, __) => const ActivityLogScreen(),
                  ),
                  GoRoute(
                    path: 'backup-recovery',
                    builder: (_, __) => const BackupRecoveryScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
