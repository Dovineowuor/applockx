import 'package:flutter/material.dart';

enum ScreenSize { mobile, tablet, desktop }

/// Provides responsive layout information to the widget tree.
///
/// Usage:
/// ```dart
/// LayoutBuilder(
///   builder: (context, constraints) {
///     final size = ResponsiveLayout.screenSizeOf(context);
///     if (size == ScreenSize.desktop) { ... }
///   },
/// )
/// ```
class ResponsiveLayout extends StatelessWidget {
  final Widget Function(BuildContext context, ScreenSize screenSize) builder;

  const ResponsiveLayout({super.key, required this.builder});

  static const double mobileBreakpoint = 600;
  static const double tabletBreakpoint = 1024;
  static const double maxContentWidth = 1200;

  /// Current screen size based on the widest axis.
  static ScreenSize screenSizeOf(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= tabletBreakpoint) return ScreenSize.desktop;
    if (width >= mobileBreakpoint) return ScreenSize.tablet;
    return ScreenSize.mobile;
  }

  /// Whether the current layout is mobile (narrow phone).
  static bool isMobile(BuildContext context) =>
      screenSizeOf(context) == ScreenSize.mobile;

  /// Whether the current layout is tablet (landscape phone / small tablet).
  static bool isTablet(BuildContext context) =>
      screenSizeOf(context) == ScreenSize.tablet;

  /// Whether the current layout is desktop (large tablet / laptop / monitor).
  static bool isDesktop(BuildContext context) =>
      screenSizeOf(context) == ScreenSize.desktop;

  /// Whether we should show a side navigation (rail/drawer) instead of bottom nav.
  static bool useWideLayout(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= tabletBreakpoint;

  /// Content padding that adapts to screen width.
  static EdgeInsets contentPadding(BuildContext context) {
    final size = screenSizeOf(context);
    switch (size) {
      case ScreenSize.mobile:
        return const EdgeInsets.symmetric(horizontal: 16);
      case ScreenSize.tablet:
        return const EdgeInsets.symmetric(horizontal: 24);
      case ScreenSize.desktop:
        return const EdgeInsets.symmetric(horizontal: 32);
    }
  }

  /// Horizontal margin that centers content on wide screens.
  static EdgeInsets centeringMargin(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    if (screenWidth <= maxContentWidth) return EdgeInsets.zero;
    final margin = (screenWidth - maxContentWidth) / 2;
    return EdgeInsets.symmetric(horizontal: margin);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = _sizeFromWidth(constraints.maxWidth);
        return _ResponsiveScope(screenSize: size, child: builder(context, size));
      },
    );
  }

  static ScreenSize _sizeFromWidth(double width) {
    if (width >= tabletBreakpoint) return ScreenSize.desktop;
    if (width >= mobileBreakpoint) return ScreenSize.tablet;
    return ScreenSize.mobile;
  }
}

/// InheritedWidget to propagate [ScreenSize] down the tree without
/// requiring a [LayoutBuilder] at every level.
class _ResponsiveScope extends InheritedWidget {
  final ScreenSize screenSize;

  const _ResponsiveScope({required this.screenSize, required super.child});

  static ScreenSize of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<_ResponsiveScope>()?.screenSize ??
        ScreenSize.mobile;
  }

  @override
  bool updateShouldNotify(_ResponsiveScope oldWidget) =>
      screenSize != oldWidget.screenSize;
}

/// Extension on BuildContext for convenient access to responsive info.
extension ResponsiveContext on BuildContext {
  ScreenSize get screenSize => _ResponsiveScope.of(this);
  bool get isMobile => screenSize == ScreenSize.mobile;
  bool get isTablet => screenSize == ScreenSize.tablet;
  bool get isDesktop => screenSize == ScreenSize.desktop;
  bool get useWideLayout => MediaQuery.sizeOf(this).width >= ResponsiveLayout.tabletBreakpoint;

  /// Returns a value based on the current screen size.
  T responsiveValue<T>({required T mobile, T? tablet, T? desktop}) {
    switch (screenSize) {
      case ScreenSize.mobile:
        return mobile;
      case ScreenSize.tablet:
        return tablet ?? mobile;
      case ScreenSize.desktop:
        return desktop ?? tablet ?? mobile;
    }
  }
}

/// Constrains content to [ResponsiveLayout.maxContentWidth] on wide screens,
/// centering it with auto margins.
class CenteredContent extends StatelessWidget {
  final Widget child;
  final double? maxWidth;
  final EdgeInsetsGeometry? padding;

  const CenteredContent({
    super.key,
    required this.child,
    this.maxWidth,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveMaxWidth = maxWidth ?? ResponsiveLayout.maxContentWidth;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: effectiveMaxWidth),
        child: Padding(
          padding: padding ?? ResponsiveLayout.contentPadding(context),
          child: child,
        ),
      ),
    );
  }
}
