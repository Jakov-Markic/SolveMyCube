import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';
import 'cube_colors.dart';

/// Builds the app's [ThemeData] for one brightness from the design tokens.
abstract final class AppTheme {
  static ThemeData build({required Brightness brightness, String bodyFont = AppFonts.defaultBody}) {
    final palette = AppPalette.of(brightness);
    final scheme = palette.toColorScheme(brightness);
    final text = buildTextTheme(bodyFont, palette.text, palette.textMuted);
    final controlShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md));
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: bodyFont,
      textTheme: text,
      scaffoldBackgroundColor: palette.bg,
      canvasColor: palette.bg,
      dividerTheme: DividerThemeData(color: palette.border, thickness: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: palette.bg,
        foregroundColor: palette.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.headlineMedium,
      ),
      cardTheme: CardThemeData(
        color: palette.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: palette.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(shape: controlShape)),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: controlShape,
          side: BorderSide(color: palette.border),
          foregroundColor: palette.text,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      extensions: [AppTokens.from(palette), const CubeColors(), AppTextStyles.build(palette.text)],
    );
  }
}
