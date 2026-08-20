import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// The base surface used across AppLockX: a blurred, translucent panel
/// with a hairline border. Optionally traces the border in the signature
/// violet->cyan gradient for elevated/active states — used sparingly.
class GlassSurface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool gradientBorder;
  final VoidCallback? onTap;

  const GlassSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
    this.gradientBorder = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: AppColors.glassFill,
            borderRadius: BorderRadius.circular(radius),
            border: gradientBorder ? null : Border.all(color: AppColors.glassBorder),
          ),
          child: child,
        ),
      ),
    );

    final wrapped = gradientBorder
        ? Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              gradient: AppColors.signatureGradient,
            ),
            padding: const EdgeInsets.all(1),
            child: content,
          )
        : content;

    if (onTap == null) return wrapped;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: wrapped,
      ),
    );
  }
}
