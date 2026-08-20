import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/layout/responsive_layout.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/glass_surface.dart';
import '../../../session/presentation/providers/session_provider.dart';
import '../../domain/entities/auth_state.dart';
import '../providers/auth_provider.dart';
import '../widgets/pin_pad.dart';

class UnlockScreen extends ConsumerStatefulWidget {
  const UnlockScreen({super.key});

  @override
  ConsumerState<UnlockScreen> createState() => _UnlockScreenState();
}

class _UnlockScreenState extends ConsumerState<UnlockScreen> {
  String _pin = '';
  String? _error;
  bool _verifying = false;
  Timer? _lockoutTimer;
  int _lockoutSecondsRemaining = 0;

  @override
  void dispose() {
    _lockoutTimer?.cancel();
    super.dispose();
  }

  void _startLockoutTimer(DateTime lockoutUntil) {
    _lockoutTimer?.cancel();
    final remaining = lockoutUntil.difference(DateTime.now());
    if (remaining.isNegative) {
      _lockoutSecondsRemaining = 0;
      return;
    }
    _lockoutSecondsRemaining = remaining.inSeconds;
    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final now = DateTime.now();
      if (now.isAfter(lockoutUntil)) {
        timer.cancel();
        setState(() {
          _lockoutSecondsRemaining = 0;
          _error = null;
        });
        ref.read(authStateProvider.notifier).refresh();
        return;
      }
      setState(() {
        _lockoutSecondsRemaining = lockoutUntil.difference(now).inSeconds;
      });
    });
  }

  Future<void> _submit() async {
    setState(() => _verifying = true);
    final ok = await ref.read(authStateProvider.notifier).unlockWithPin(_pin);
    setState(() {
      _verifying = false;
      _pin = '';
      _error = ok ? null : 'Incorrect PIN';
    });
    if (ok) {
      _lockoutTimer?.cancel();
      ref.read(sessionProvider.notifier).issue();
      if (mounted) context.go('/dashboard');
    }
  }

  Future<void> _tryBiometric() async {
    final ok = await ref.read(authStateProvider.notifier).unlockWithBiometric();
    if (ok) {
      ref.read(sessionProvider.notifier).issue();
      if (mounted) context.go('/dashboard');
    }
  }

  void _onDigit(String d) {
    if (_pin.length >= AppConstants.pinMaxLength) return;
    setState(() {
      _pin += d;
      _error = null;
    });
  }

  void _onBackspace() {
    if (_pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  void _showStartFreshDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Start fresh?'),
        content: const Text(
          'This will delete your PIN and all app data. '
          'You\'ll need to set up AppLockX again from the beginning.',
          style: TextStyle(fontSize: 14, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await ref.read(authStateProvider.notifier).wipeAndReset();
              if (context.mounted) context.go('/onboarding');
            },
            child: const Text('Delete all',
                style: TextStyle(color: AppColors.untrusted)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authAsync = ref.watch(authStateProvider);
    final AuthState? authState = authAsync.value;
    final lockedOut = authState?.isLockedOut ?? false;
    final lockoutUntil = authState?.lockoutUntil;
    final isWide = context.useWideLayout;

    if (lockedOut && lockoutUntil != null && _lockoutSecondsRemaining == 0) {
      _startLockoutTimer(lockoutUntil);
    }

    final pinContent = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 40),
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: AppColors.signatureGradient,
          ),
          child: const Icon(Icons.lock_outline, color: Colors.white, size: 28),
        ),
        const SizedBox(height: 20),
        Text('AppLockX is locked',
            style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 6),
        Text(
          lockedOut
              ? _lockoutSecondsRemaining > 0
                  ? 'Too many failed attempts. Try again in ${_lockoutSecondsRemaining}s.'
                  : 'Too many failed attempts. Try again later.'
              : 'Enter your PIN to continue',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 32),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(AppConstants.pinMaxLength, (i) {
            final filled = i < _pin.length;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: const EdgeInsets.symmetric(horizontal: 6),
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: filled ? AppColors.primary : AppColors.glassFillStrong,
              ),
            );
          }),
        ),
        if (_error != null) ...[
          const SizedBox(height: 14),
          GlassSurface(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            radius: 12,
            child: Text(_error!,
                style:
                    const TextStyle(color: AppColors.untrusted, fontSize: 13)),
          ),
        ],
        const SizedBox(height: 32),
        if (_verifying)
          const CircularProgressIndicator(color: AppColors.primary)
        else
          Opacity(
            opacity: lockedOut ? 0.4 : 1.0,
            child: IgnorePointer(
              ignoring: lockedOut,
              child: PinPad(
                onDigit: _onDigit,
                onBackspace: _onBackspace,
                showBiometric: authState?.biometricEnabled ?? false,
                onBiometric: _tryBiometric,
                onSubmit: _submit,
                showSubmit: _pin.length >= AppConstants.pinMinLength,
              ),
            ),
          ),
        const SizedBox(height: 24),
        if (!lockedOut)
          TextButton(
            onPressed: () => _showStartFreshDialog(context),
            child: const Text(
              'Start fresh',
              style: TextStyle(
                color: AppColors.textDisabled,
                fontSize: 13,
              ),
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
                  child: SingleChildScrollView(
                    child: SizedBox(
                      width: 400,
                      child: pinContent,
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: pinContent,
                ),
        ),
      ),
    );
  }
}
