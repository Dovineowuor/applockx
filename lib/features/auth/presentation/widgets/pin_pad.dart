import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/glass_surface.dart';

/// Reusable numeric PIN pad — minimal glass keys, no fills except on press.
class PinPad extends StatelessWidget {
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback? onBiometric;
  final VoidCallback? onSubmit;
  final bool showBiometric;
  final bool showSubmit;

  const PinPad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    this.onBiometric,
    this.onSubmit,
    this.showBiometric = false,
    this.showSubmit = false,
  });

  @override
  Widget build(BuildContext context) {
    final rows = <List<String>>[
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: row.map((d) => _PinKey(label: d, onTap: () => onDigit(d))).toList(),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              showBiometric
                  ? _PinKey(icon: Icons.fingerprint, onTap: onBiometric ?? () {})
                  : const SizedBox(width: 72, height: 72),
              _PinKey(label: '0', onTap: () => onDigit('0')),
              showSubmit
                  ? _PinKey(icon: Icons.check, onTap: onSubmit ?? () {})
                  : _PinKey(icon: Icons.backspace_outlined, onTap: onBackspace),
            ],
          ),
        ),
        if (showSubmit)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: _PinKey(icon: Icons.backspace_outlined, onTap: onBackspace),
          ),
      ],
    );
  }
}

class _PinKey extends StatelessWidget {
  final String? label;
  final IconData? icon;
  final VoidCallback onTap;

  const _PinKey({this.label, this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      height: 72,
      child: GlassSurface(
        radius: 36,
        padding: EdgeInsets.zero,
        onTap: onTap,
        child: Center(
          child: label != null
              ? Text(label!,
                  style: const TextStyle(
                      fontSize: 22, color: AppColors.textPrimary, fontWeight: FontWeight.w500))
              : Icon(icon, color: AppColors.textSecondary, size: 20),
        ),
      ),
    );
  }
}
