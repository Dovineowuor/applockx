import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/layout/responsive_layout.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class OnboardingPage {
  final IconData icon;
  final String title;
  final String description;

  const OnboardingPage({
    required this.icon,
    required this.title,
    required this.description,
  });
}

const _pages = [
  OnboardingPage(
    icon: Icons.shield_outlined,
    title: 'Device Security Control Plane',
    description:
        'AppLockX goes beyond simple app locking. It is a layered enforcement system combining adaptive authentication with native Android security primitives.',
  ),
  OnboardingPage(
    icon: Icons.lock_outline,
    title: 'Adaptive Authentication',
    description:
        'PIN, biometrics, and passkeys work together with exponential backoff lockout. Your identity is verified — every time, on every access.',
  ),
  OnboardingPage(
    icon: Icons.notifications_off_outlined,
    title: 'Notification Privacy',
    description:
        'Sensitive notification content from locked apps is masked automatically. No more accidental leaks on your lock screen.',
  ),
  OnboardingPage(
    icon: Icons.security_outlined,
    title: 'Anti-Theft Intelligence',
    description:
        'Adaptive risk scoring detects anomalies — failed unlock bursts, accessibility tampering, unknown-location access — and escalates authentication requirements dynamically.',
  ),
  OnboardingPage(
    icon: Icons.admin_panel_settings_outlined,
    title: 'Enterprise-Grade Governance',
    description:
        'Device Owner provisioning enables system-level enforcement: uninstall prevention, app restrictions, and controlled system configuration.',
  ),
];

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _currentPage = 0;

  void _next() {
    if (_currentPage < _pages.length - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    } else {
      _complete();
    }
  }

  void _skip() {
    _controller.animateToPage(
      _pages.length - 1,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _complete() async {
    await ref.read(authStateProvider.notifier).completeOnboarding();
    if (mounted) context.go('/permissions');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _currentPage == _pages.length - 1;
    final isWide = context.useWideLayout;

    final body = Column(
      children: [
        if (!isLast)
          Align(
            alignment: Alignment.topRight,
            child: TextButton(
              onPressed: _skip,
              child: const Text(
                'Skip',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
              ),
            ),
          )
        else
          const SizedBox(height: 48),
        Expanded(
          child: PageView.builder(
            controller: _controller,
            itemCount: _pages.length,
            onPageChanged: (i) => setState(() => _currentPage = i),
            itemBuilder: (context, i) {
              final page = _pages[i];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 96,
                      height: 96,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppColors.signatureGradient,
                      ),
                      child: Icon(page.icon, color: Colors.white, size: 40),
                    ),
                    const SizedBox(height: 40),
                    Text(
                      page.title,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      page.description,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontSize: 15,
                            height: 1.5,
                          ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 0, 32, 48),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_pages.length, (i) {
                  final active = i == _currentPage;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: active
                          ? AppColors.primary
                          : AppColors.glassFillStrong,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _next,
                  child: Text(isLast ? 'Get Started' : 'Next'),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.6),
            radius: 1.2,
            colors: [Color(0xFF120E2A), AppColors.background],
            stops: [0.0, 0.7],
          ),
        ),
        child: SafeArea(
          child: isWide
              ? Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 500),
                    child: body,
                  ),
                )
              : body,
        ),
      ),
    );
  }
}
