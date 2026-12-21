import 'package:flutter/material.dart';

/// Font families. Space Grotesk for headlines, JetBrains Mono for moves and
/// the timer; the body family is the user's font setting (Roboto default).
/// The font files are not bundled yet (task D0-2), so the platform falls back
/// to its default sans/mono font when a family is missing.
abstract final class AppFonts {
  static const String headline = 'Space Grotesk';
  static const String mono = 'JetBrains Mono';
  static const String defaultBody = 'Roboto';
  static const List<String> monoFallback = ['monospace', 'Courier'];
}

/// The 12 text styles of the design (DESIGN_SYSTEM.md "Type").
@immutable
class AppTextStyles extends ThemeExtension<AppTextStyles> {
  const AppTextStyles({
    required this.timer,
    required this.monoXL,
    required this.monoL,
    required this.monoM,
    required this.overline,
  });

  factory AppTextStyles.build(Color text) => AppTextStyles(
    timer: _mono(64, FontWeight.bold, text),
    monoXL: _mono(44, FontWeight.bold, text),
    monoL: _mono(20, FontWeight.bold, text),
    monoM: _mono(15, FontWeight.w500, text),
    overline: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.bold,
      letterSpacing: 12 * 0.08,
      color: text,
    ),
  );

  final TextStyle timer;
  final TextStyle monoXL;
  final TextStyle monoL;
  final TextStyle monoM;
  final TextStyle overline;

  static AppTextStyles of(BuildContext context) =>
      Theme.of(context).extension<AppTextStyles>() ??
      AppTextStyles.build(Theme.of(context).colorScheme.onSurface);

  static TextStyle _mono(double size, FontWeight weight, Color color) => TextStyle(
    fontFamily: AppFonts.mono,
    fontFamilyFallback: AppFonts.monoFallback,
    fontSize: size,
    fontWeight: weight,
    color: color,
  );

  @override
  AppTextStyles copyWith() => this;

  @override
  AppTextStyles lerp(AppTextStyles? other, double t) => other ?? this;
}

/// Material text theme mapped to the design's scale. Headlines use
/// [AppFonts.headline]; body and labels use [bodyFont].
TextTheme buildTextTheme(String bodyFont, Color text, Color muted) {
  TextStyle head(double size, FontWeight w, double tracking) => TextStyle(
    fontFamily: AppFonts.headline,
    fontSize: size,
    fontWeight: w,
    letterSpacing: tracking,
    color: text,
  );
  TextStyle body(double size, FontWeight w, [Color? color]) =>
      TextStyle(fontFamily: bodyFont, fontSize: size, fontWeight: w, color: color ?? text);
  return TextTheme(
    headlineLarge: head(28, FontWeight.bold, -1),
    headlineMedium: head(22, FontWeight.bold, -0.5),
    headlineSmall: head(22, FontWeight.bold, -0.5),
    titleLarge: head(18, FontWeight.w500, 0),
    titleMedium: head(18, FontWeight.w500, 0),
    titleSmall: body(15, FontWeight.w500),
    bodyLarge: body(16, FontWeight.normal),
    bodyMedium: body(14, FontWeight.normal),
    bodySmall: body(12, FontWeight.normal, muted),
    labelLarge: body(15, FontWeight.w500),
    labelMedium: body(13, FontWeight.w500),
    labelSmall: body(12, FontWeight.normal, muted),
  );
}
