import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/layout/responsive_layout.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/glass_surface.dart';
import '../providers/auth_provider.dart';
import '../widgets/pin_pad.dart';

/// Two-step PIN setup: enter → confirm → success → redirect.
class PinSetupScreen extends ConsumerStatefulWidget {
  const PinSetupScreen({super.key});

  @override
  ConsumerState<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends ConsumerState<PinSetupScreen> {
  String _pin = '';
  String? _firstPin;
  String? _error;
  bool _settingUp = false;

  bool get _isConfirm => _firstPin != null;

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

  void _submit() {
    if (_pin.length < AppConstants.pinMinLength) return;

    if (!_isConfirm) {
      // First entry done — move to confirm step.
      setState(() {
        _firstPin = _pin;
        _pin = '';
        _error = null;
      });
    } else {
      _confirm();
    }
  }

  void _reset() => setState(() {
        _pin = '';
        _firstPin = null;
        _error = null;
      });

  Future<void> _confirm() async {
    if (_pin != _firstPin) {
      setState(() {
        _error = 'PINs do not match. Try again.';
        _pin = '';
      });
      return;
    }

    setState(() => _settingUp = true);
    await ref.read(authStateProvider.notifier).setupPin(_pin);
    setState(() => _settingUp = false);
    if (mounted) context.go('/dashboard');
  }

  @override
  Widget build(BuildContext context) {
    final isWide = context.useWideLayout;

    final pinContent = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 32),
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
        Text(
          _isConfirm ? 'Confirm your PIN' : 'Set a PIN',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 6),
        Text(
          _isConfirm
              ? 'Re-enter your PIN to confirm'
              : 'This PIN will be required to unlock protected apps',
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
          const SizedBox(height: 8),
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: _reset,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Text('Try again',
                    style: TextStyle(color: AppColors.primary, fontSize: 13)),
              ),
            ),
          ),
        ],
        const SizedBox(height: 32),
        if (_settingUp)
          const CircularProgressIndicator(color: AppColors.primary)
        else
          PinPad(
            onDigit: _onDigit,
            onBackspace: _onBackspace,
            onSubmit: _submit,
            showSubmit: _pin.length >= AppConstants.pinMinLength,
          ),
        const SizedBox(height: 24),
        if (_isConfirm)
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _reset,
              child: const Text('Start over'),
            ),
          ),
        const SizedBox(height: 16),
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
