import 'package:cube_core/cube_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:solve_my_cube/app/app.dart';
import 'package:solve_my_cube/app/app_scope.dart';
import 'package:solve_my_cube/app/theme/app_spacing.dart';
import 'package:solve_my_cube/app/theme/app_theme.dart';
import 'package:solve_my_cube/app/widgets/mode_switch.dart';
import 'package:solve_my_cube/features/settings/application/settings_controller.dart';
import 'package:solve_my_cube/features/settings/data/settings_repository.dart';
import 'package:solve_my_cube/features/solve/application/solution_controller.dart';

Future<void> _pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    SolveMyCubeApp(
      services: AppServices(settings: SettingsController(InMemorySettingsRepository())),
    ),
  );
}

Widget _withBottomInset(double inset, ValueChanged<double> onPadding) => MediaQuery(
  data: MediaQueryData(
    viewPadding: EdgeInsets.only(bottom: inset),
    padding: EdgeInsets.only(bottom: inset),
  ),
  child: Builder(
    builder: (context) {
      onPadding(pageBottomPadding(context));
      return const SizedBox();
    },
  ),
);

void main() {
  testWidgets('selected mode segment fills the whole switch height', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(brightness: Brightness.dark),
        home: Scaffold(
          body: Center(
            child: ModeSwitch<int>(
              value: 0,
              onChanged: (_) {},
              options: const [ModeOption(0, 'System'), ModeOption(1, 'Dark')],
            ),
          ),
        ),
      ),
    );
    final selected = find.ancestor(of: find.text('System'), matching: find.byType(Material));
    final inner = kTouchTarget - 2 * AppSpacing.xs;
    expect(tester.getSize(selected.first).height, inner);
  });

  testWidgets('bottom padding grows only for three-button navigation', (tester) async {
    late double gesture;
    late double buttons;
    await tester.pumpWidget(_withBottomInset(24, (p) => gesture = p));
    await tester.pumpWidget(_withBottomInset(48, (p) => buttons = p));
    expect(gesture, AppSpacing.lg);
    expect(buttons, AppSpacing.lg + 48);
  });

  testWidgets('home has no History button', (tester) async {
    await _pumpApp(tester);
    expect(find.text('History'), findsNothing);
    expect(find.byIcon(Icons.history), findsNothing);
  });

  testWidgets('"Change in Settings" opens Settings with the solver box', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('3×3').first);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Change in Settings'), 200);
    await tester.tap(find.text('Change in Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Solve method'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
    expect(find.byKey(const ValueKey('solver-box')), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Change in Settings'), findsOneWidget);
  });

  test('solution playback starts at the slow speed and can speed up', () {
    final c = SolutionController(initialState: CubeState.solved(), solverId: 'cfop');
    expect(c.speed, 0.5);
    c.cycleSpeed();
    expect(c.speed, 1);
    c.cycleSpeed();
    expect(c.speed, 2);
    c.cycleSpeed();
    expect(c.speed, 0.5);
    c.dispose();
  });
}
