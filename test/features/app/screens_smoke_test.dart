import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:solve_my_cube/app/app.dart';
import 'package:solve_my_cube/app/app_scope.dart';
import 'package:solve_my_cube/features/settings/application/settings_controller.dart';
import 'package:solve_my_cube/features/settings/data/settings_repository.dart';

Future<SettingsController> _pumpApp(WidgetTester tester, ThemeMode mode) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final settings = SettingsController(InMemorySettingsRepository(AppSettings(themeMode: mode)));
  await tester.pumpWidget(SolveMyCubeApp(services: AppServices(settings: settings)));
  return settings;
}

void main() {
  for (final mode in [ThemeMode.dark, ThemeMode.light]) {
    testWidgets('home, picker, preview and manual input build ($mode)', (tester) async {
      await _pumpApp(tester, mode);
      expect(find.text('Scan your 3×3'), findsOneWidget);
      expect(find.text('POPULAR PUZZLES'), findsOneWidget);

      await tester.tap(find.text('All puzzles'));
      await tester.pumpAndSettle();
      expect(find.text('Choose puzzle'), findsOneWidget);
      await tester.tap(find.text('Other'));
      await tester.pump();
      expect(find.text('Megaminx'), findsOneWidget);

      await tester.tap(find.text('Megaminx'));
      await tester.pumpAndSettle();
      expect(find.text('Kilominx'), findsOneWidget); // family neighbour
      await tester.tap(find.text('Kilominx'));
      await tester.pumpAndSettle();
      expect(find.text('Megaminx'), findsWidgets);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enter colours by hand'));
      await tester.pumpAndSettle();
      expect(find.text('Paint your cube'), findsOneWidget);
      expect(find.text('54 stickers left'), findsOneWidget);
      await tester.tap(find.text('2D faces'));
      await tester.pump();
      expect(find.text('Front face'), findsOneWidget);
    });
  }

  testWidgets('no camera shows a message instead of crashing', (tester) async {
    await _pumpApp(tester, ThemeMode.dark);
    await tester.tap(find.text('Scan your 3×3'));
    await tester.pump();
    expect(find.textContaining('No camera found'), findsOneWidget);
  });

  testWidgets('settings theme switch updates the app instantly', (tester) async {
    final settings = await _pumpApp(tester, ThemeMode.dark);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(settings.settings.themeMode, ThemeMode.light);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.light);
  });

  testWidgets('timer tab shows a scramble and the hold card', (tester) async {
    await _pumpApp(tester, ThemeMode.dark);
    await tester.tap(find.text('Timer'));
    await tester.pumpAndSettle();
    expect(find.text('HOLD TO START'), findsOneWidget);
    expect(find.text('00:00.00'), findsOneWidget);
  });
}
