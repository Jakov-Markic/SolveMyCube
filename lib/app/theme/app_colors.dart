import 'package:flutter/material.dart';

/// Colour tokens from DESIGN_SYSTEM.md (v4). The only place in the app
/// with UI hex colours; everything else reads them through the theme.
class AppPalette {
  const AppPalette({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.surface3,
    required this.border,
    required this.text,
    required this.textMuted,
    required this.primary,
    required this.onPrimary,
    required this.success,
    required this.warning,
    required this.danger,
    required this.scrim,
    required this.softAlpha,
  });

  final Color bg;
  final Color surface;
  final Color surface2;
  final Color surface3;
  final Color border;
  final Color text;
  final Color textMuted;
  final Color primary;
  final Color onPrimary;
  final Color success;
  final Color warning;
  final Color danger;
  final Color scrim;

  /// Opacity of "soft" fills (primary-soft and friends).
  final double softAlpha;

  static const dark = AppPalette(
    bg: Color(0xFF0E151C),
    surface: Color(0xFF16212B),
    surface2: Color(0xFF1E2B38),
    surface3: Color(0xFF27394A),
    border: Color(0xFF2C3E50),
    text: Color(0xFFEAF1F7),
    textMuted: Color(0xFF93A4B5),
    primary: Color(0xFF6EC1F0),
    onPrimary: Color(0xFF06202F),
    success: Color(0xFF3DB46D),
    warning: Color(0xFFF7B53B),
    danger: Color(0xFFF2555A),
    scrim: Color(0xFF000000),
    softAlpha: 0.16,
  );

  static const light = AppPalette(
    bg: Color(0xFFF3F6F9),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFEAF0F5),
    surface3: Color(0xFFDCE6EE),
    border: Color(0xFFD3DEE7),
    text: Color(0xFF0E1A24),
    textMuted: Color(0xFF5B6C7C),
    // Design token is #1A7DC0 (4.43:1 with white); darkened to reach 4.5:1.
    primary: Color(0xFF1878BA),
    onPrimary: Color(0xFFFFFFFF),
    success: Color(0xFF1E9A55),
    warning: Color(0xFFC27A00),
    danger: Color(0xFFD93A40),
    scrim: Color(0xFF0E1A24),
    softAlpha: 0.12,
  );

  static AppPalette of(Brightness brightness) => brightness == Brightness.dark ? dark : light;

  ColorScheme toColorScheme(Brightness brightness) => ColorScheme(
    brightness: brightness,
    primary: primary,
    onPrimary: onPrimary,
    secondary: primary,
    onSecondary: onPrimary,
    error: danger,
    onError: onPrimary,
    surface: surface,
    onSurface: text,
    onSurfaceVariant: textMuted,
    surfaceContainerLowest: bg,
    surfaceContainerLow: surface,
    surfaceContainer: surface2,
    surfaceContainerHigh: surface3,
    surfaceContainerHighest: surface3,
    outline: textMuted,
    outlineVariant: border,
    primaryContainer: primary.withValues(alpha: softAlpha),
    onPrimaryContainer: text,
    scrim: scrim,
  );
}

/// Theme tokens Material's [ColorScheme] has no slot for.
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.bg,
    required this.success,
    required this.warning,
    required this.softAlpha,
  });

  factory AppTokens.from(AppPalette p) =>
      AppTokens(bg: p.bg, success: p.success, warning: p.warning, softAlpha: p.softAlpha);

  final Color bg;
  final Color success;
  final Color warning;
  final double softAlpha;

  /// A "soft" tinted fill of [color] (for example primary-soft).
  Color soft(Color color) => color.withValues(alpha: softAlpha);

  static AppTokens of(BuildContext context) =>
      Theme.of(context).extension<AppTokens>() ??
      AppTokens.from(AppPalette.of(Theme.of(context).brightness));

  @override
  AppTokens copyWith({Color? bg, Color? success, Color? warning}) => AppTokens(
    bg: bg ?? this.bg,
    success: success ?? this.success,
    warning: warning ?? this.warning,
    softAlpha: softAlpha,
  );

  @override
  AppTokens lerp(AppTokens? other, double t) {
    if (other == null) return this;
    return AppTokens(
      bg: Color.lerp(bg, other.bg, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      softAlpha: softAlpha + (other.softAlpha - softAlpha) * t,
    );
  }
}
