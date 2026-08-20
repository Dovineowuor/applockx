import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/layout/responsive_layout.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/glass_surface.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isWide = context.useWideLayout;

    final body = Column(
      children: [
        const Spacer(flex: 3),
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: AppColors.signatureGradient,
          ),
          child: const Icon(Icons.lock_outline, color: Colors.white, size: 34),
        ),
        const SizedBox(height: 32),
        Text(
          'Welcome to AppLockX',
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: 12),
        Text(
          'Choose how you want to get started.\nYou can always create an account later.',
          textAlign: TextAlign.center,
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(fontSize: 15, height: 1.5),
        ),
        const Spacer(flex: 2),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => context.go('/pin-setup'),
            icon: const Icon(Icons.person_add_outlined, size: 20),
            label: const Text('Create Account'),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: GlassSurface(
            padding: const EdgeInsets.symmetric(vertical: 16),
            onTap: () => context.go('/pin-setup'),
            child: const Center(
              child: Text(
                'Use as Guest',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Guest mode stores all data locally on this device.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontSize: 12,
                color: AppColors.textDisabled,
              ),
        ),
        const Spacer(flex: 1),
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
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: body,
                    ),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: body,
                ),
        ),
      ),
    );
  }
}
