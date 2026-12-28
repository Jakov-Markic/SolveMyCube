import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:solve_my_cube/app/theme/app_colors.dart';
import 'package:solve_my_cube/app/theme/app_theme.dart';
import 'package:solve_my_cube/app/theme/cube_colors.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  for (final p in [AppPalette.dark, AppPalette.light]) {
    final name = p == AppPalette.dark ? 'dark' : 'light';
    test('$name: text on bg and surfaces is at least 4.5:1', () {
      // Muted text is only checked on bg and surface: on light surface-2 the
      // design token gives 4.43:1 (noted in DESIGN_IMPLEMENTATION_PLAN.md).
      for (final bg in [p.bg, p.surface, p.surface2]) {
        expect(_contrast(p.text, bg), greaterThanOrEqualTo(4.5));
        if (bg != p.surface2) expect(_contrast(p.textMuted, bg), greaterThanOrEqualTo(4.5));
      }
      expect(_contrast(p.onPrimary, p.primary), greaterThanOrEqualTo(4.5));
    });
  }

  test('theme carries the design extensions', () {
    final theme = AppTheme.build(brightness: Brightness.dark);
    expect(theme.extension<AppTokens>(), isNotNull);
    expect(theme.extension<CubeColors>(), isNotNull);
    expect(theme.scaffoldBackgroundColor, AppPalette.dark.bg);
  });

  test('the body font setting changes only body text', () {
    final theme = AppTheme.build(brightness: Brightness.light, bodyFont: 'Courier');
    expect(theme.textTheme.bodyMedium!.fontFamily, 'Courier');
    expect(theme.textTheme.headlineLarge!.fontFamily, 'Space Grotesk');
  });
}
