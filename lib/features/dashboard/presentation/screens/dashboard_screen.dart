import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/layout/responsive_layout.dart';
import '../../../../core/network/method_channel_service.dart';
import '../../../../core/platform/platform_capabilities.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glass_surface.dart';
import '../../../../core/widgets/scan_ring.dart';
import '../../../anti_theft/presentation/providers/anti_theft_provider.dart';
import '../../../app_lock/presentation/providers/app_lock_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../dpc/presentation/providers/dpc_provider.dart';
import '../../../session/presentation/providers/session_provider.dart';
import '../widgets/security_status_card.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    // Start the foreground enforcement service on Android with current stats.
    if (PlatformCapabilities.supportsForegroundEnforcement) {
      Future.microtask(() async {
        try {
          final locked = ref.read(lockedAppsCountProvider).valueOrNull ?? 0;
          final score = ref.read(currentRiskScoreProvider);
          await MethodChannelService.instance
              .startForegroundEnforcementService(
                lockedCount: locked,
                riskScore: score,
              );
        } catch (_) {}
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lockedCount = ref.watch(lockedAppsCountProvider);
    final riskLabel = ref.watch(riskLevelLabelProvider);
    final riskScore = ref.watch(currentRiskScoreProvider);
    final dpcAsync = ref.watch(dpcControllerProvider);
    final session = ref.watch(sessionProvider);
    final riskColor = AppColors.riskColor(riskScore);
    final isWide = context.useWideLayout;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('AppLockX'),
        actions: [
          IconButton(
            icon: const Icon(Icons.lock_outline),
            tooltip: 'Lock now',
            onPressed: () {
              ref.read(authStateProvider.notifier).lock();
              ref.read(sessionProvider.notifier).invalidate();
              context.go('/unlock');
            },
          ),
        ],
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.9),
            radius: 1.1,
            colors: [Color(0xFF120E2A), AppColors.background],
            stops: [0.0, 0.65],
          ),
        ),
        child: RefreshIndicator(
          color: AppColors.primary,
          backgroundColor: AppColors.backgroundElevated,
          onRefresh: () async {
            await ref.read(appLockControllerProvider.notifier).refresh();
            await ref.read(dpcControllerProvider.notifier).refresh();
          },
          child: CenteredContent(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                0,
                MediaQuery.of(context).padding.top + 72,
                0,
                24,
              ),
              children: [
                if (isWide)
                  _WideDashboard(
                    riskScore: riskScore,
                    riskLabel: riskLabel,
                    riskColor: riskColor,
                    session: session,
                    lockedCount: lockedCount,
                    dpcAsync: dpcAsync,
                  )
                else
                  _NarrowDashboard(
                    riskScore: riskScore,
                    riskLabel: riskLabel,
                    riskColor: riskColor,
                    session: session,
                    lockedCount: lockedCount,
                    dpcAsync: dpcAsync,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Mobile / narrow tablet layout — stacked vertically.
class _NarrowDashboard extends StatelessWidget {
  final double riskScore;
  final String riskLabel;
  final Color riskColor;
  final dynamic session;
  final AsyncValue<int> lockedCount;
  final AsyncValue<dynamic> dpcAsync;

  const _NarrowDashboard({
    required this.riskScore,
    required this.riskLabel,
    required this.riskColor,
    required this.session,
    required this.lockedCount,
    required this.dpcAsync,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SecurityHero(
          riskScore: riskScore,
          riskLabel: riskLabel,
          riskColor: riskColor,
          session: session,
        ),
        const SizedBox(height: 24),
        Text('Overview', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        _OverviewGrid(
          lockedCount: lockedCount,
          riskLabel: riskLabel,
          riskColor: riskColor,
          dpcAsync: dpcAsync,
        ),
        const SizedBox(height: 24),
        Text('Quick actions', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        const _QuickActions(),
      ],
    );
  }
}

/// Desktop / wide tablet layout — side-by-side where it makes sense.
class _WideDashboard extends StatelessWidget {
  final double riskScore;
  final String riskLabel;
  final Color riskColor;
  final dynamic session;
  final AsyncValue<int> lockedCount;
  final AsyncValue<dynamic> dpcAsync;

  const _WideDashboard({
    required this.riskScore,
    required this.riskLabel,
    required this.riskColor,
    required this.session,
    required this.lockedCount,
    required this.dpcAsync,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Hero + Overview side by side
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: _SecurityHero(
                riskScore: riskScore,
                riskLabel: riskLabel,
                riskColor: riskColor,
                session: session,
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              flex: 7,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Overview', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  _OverviewGrid(
                    lockedCount: lockedCount,
                    riskLabel: riskLabel,
                    riskColor: riskColor,
                    dpcAsync: dpcAsync,
                    crossAxisCount: 2,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text('Quick actions', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        const _QuickActions(),
      ],
    );
  }
}

class _SecurityHero extends StatelessWidget {
  final double riskScore;
  final String riskLabel;
  final Color riskColor;
  final dynamic session;

  const _SecurityHero({
    required this.riskScore,
    required this.riskLabel,
    required this.riskColor,
    required this.session,
  });

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      gradientBorder: true,
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          ScanRing(
            size: 84,
            color: riskColor,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  (riskScore * 100).toStringAsFixed(0),
                  style: AppTheme.mono.copyWith(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: riskColor,
                  ),
                ),
                Text('%', style: AppTheme.mono.copyWith(fontSize: 10, color: riskColor)),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('SECURITY STATUS',
                    style: AppTheme.mono.copyWith(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                        letterSpacing: 1.2)),
                const SizedBox(height: 6),
                Text(riskLabel, style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(
                  session == null
                      ? 'Zero-trust enforcement engaged'
                      : 'Trusted session active — expires ${_formatTime(session.expiresAt)}',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(fontSize: 12.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OverviewGrid extends StatelessWidget {
  final AsyncValue<int> lockedCount;
  final String riskLabel;
  final Color riskColor;
  final AsyncValue<dynamic> dpcAsync;
  final int crossAxisCount;

  const _OverviewGrid({
    required this.lockedCount,
    required this.riskLabel,
    required this.riskColor,
    required this.dpcAsync,
    this.crossAxisCount = 2,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: crossAxisCount,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.25,
      children: [
        SecurityStatusCard(
          title: 'Locked apps',
          value: lockedCount.when(
            data: (v) => '$v',
            loading: () => '—',
            error: (_, __) => '!',
          ),
          icon: Icons.apps_outlined,
          onTap: () => context.go('/app-lock'),
        ),
        SecurityStatusCard(
          title: 'Risk level',
          value: riskLabel,
          icon: Icons.security_outlined,
          color: riskColor,
          onTap: () => context.go('/anti-theft'),
        ),
        SecurityStatusCard(
          title: 'Device Owner',
          value: dpcAsync.value?.isDeviceOwner == true ? 'Active' : 'Inactive',
          icon: Icons.admin_panel_settings_outlined,
          color: dpcAsync.value?.isDeviceOwner == true
              ? AppColors.trusted
              : AppColors.caution,
          onTap: () => context.go('/anti-theft/dpc'),
        ),
        SecurityStatusCard(
          title: 'Policy Engine',
          value: 'Manage',
          icon: Icons.rule_outlined,
          color: AppColors.gradientEnd,
          onTap: () => context.go('/anti-theft/policy'),
        ),
      ],
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _ActionTile(
            icon: Icons.apps,
            label: 'Manage app locks',
            onTap: () => context.go('/app-lock'),
          ),
          const Divider(height: 1),
          _ActionTile(
            icon: Icons.shield_moon_outlined,
            label: 'Review anti-theft events',
            onTap: () => context.go('/anti-theft'),
          ),
          const Divider(height: 1),
          _ActionTile(
            icon: Icons.settings_outlined,
            label: 'Settings',
            onTap: () => context.go('/settings'),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionTile({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: ListTile(
        leading: Icon(icon, color: AppColors.textSecondary, size: 20),
        title: Text(label,
            style:
                Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 14.5)),
        trailing: const Icon(Icons.chevron_right,
            color: AppColors.textSecondary, size: 18),
        onTap: onTap,
      ),
    );
  }
}

String _formatTime(DateTime t) {
  final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final minute = t.minute.toString().padLeft(2, '0');
  final period = t.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $period';
}
