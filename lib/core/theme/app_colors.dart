import 'package:flutter/material.dart';

/// AppLockX design tokens — minimal, dark, "active scan" futurism.
///
/// Signature gradient: violet -> cyan, used sparingly for glow, active
/// states, and the scan-ring motif. Everything else stays quiet: near-black
/// base, low-opacity glass surfaces, hairline gradient borders.
class AppColors {
  AppColors._();

  // Base
  static const Color background = Color(0xFF06080B);
  static const Color backgroundElevated = Color(0xFF0A0D12);

  // Glass surfaces (used with BackdropFilter blur)
  static const Color glassFill = Color(0x0AFFFFFF); // ~4% white
  static const Color glassFillStrong = Color(0x14FFFFFF); // ~8% white
  static const Color glassBorder = Color(0x1FFFFFFF); // ~12% white

  // Signature gradient
  static const Color gradientStart = Color(0xFF7C5CFC); // violet
  static const Color gradientEnd = Color(0xFF22D3EE); // cyan
  static const LinearGradient signatureGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [gradientStart, gradientEnd],
  );

  // Primary accent (interactive default)
  static const Color primary = Color(0xFF7C5CFC);
  static const Color primaryMuted = Color(0x267C5CFC); // 15%

  // Trust / risk states (kept semantic, desaturated to fit the palette)
  static const Color trusted = Color(0xFF4ADE80);
  static const Color caution = Color(0xFFF5B84B);
  static const Color untrusted = Color(0xFFF5636B);
  static const Color locked = Color(0xFF5B6472);

  // Text
  static const Color textPrimary = Color(0xFFEDEFF5);
  static const Color textSecondary = Color(0xFF8B93A7);
  static const Color textDisabled = Color(0xFF4A5162);

  static Color riskColor(double riskScore) {
    if (riskScore >= 0.7) return untrusted;
    if (riskScore >= 0.4) return caution;
    return trusted;
  }

  // --- Back-compat aliases (pre-redesign token names, remapped) ---
  static const Color surface = backgroundElevated;
  static const Color surfaceElevated = glassFillStrong;
  static const Color border = glassBorder;
  static const Color accent = gradientEnd;
}
