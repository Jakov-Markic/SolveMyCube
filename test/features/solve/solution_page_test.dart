import 'package:cube_core/cube_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:solve_my_cube/app/app_scope.dart';
import 'package:solve_my_cube/app/theme/app_theme.dart';
import 'package:solve_my_cube/features/settings/application/settings_controller.dart';
import 'package:solve_my_cube/features/settings/data/settings_repository.dart';
import 'package:solve_my_cube/features/solve/presentation/solution_page.dart';

Widget _app(CubeState state) => AppScope(
  services: AppServices(settings: SettingsController(InMemorySettingsRepository())),
  child: MaterialApp(
    theme: AppTheme.build(brightness: Brightness.dark),
    home: SolutionPage(initialState: state),
  ),
);

Future<void> _waitForSolver(WidgetTester tester) async {
  // The solver runs in a real isolate, so let real time pass.
  await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 3)));
  await tester.pump();
}

void main() {
  testWidgets('an impossible cube shows the error state with a way back', (tester) async {
    final g = CubeGeometry.of(3);
    final f = [...CubeState.solved().facelets];
    final (a, b) = (g.index(Face.U, 2, 2), g.index(Face.F, 0, 2));
    final t = f[a];
    f[a] = f[b];
    f[b] = t;

    await tester.pumpWidget(_app(CubeState.fromFacelets(f)));
    await _waitForSolver(tester);

    expect(find.textContaining("Couldn't solve"), findsOneWidget);
    expect(find.text('Back to stickers'), findsOneWidget);
  });

  testWidgets('a scrambled cube shows the player with the first move', (tester) async {
    await tester.pumpWidget(_app(CubeState.solved().applyAlgorithm("R U R' F2")));
    await _waitForSolver(tester);

    expect(find.textContaining('STEP 1 OF'), findsOneWidget);
    expect(find.byTooltip('Play'), findsOneWidget);
    expect(find.text('Notation'), findsOneWidget);
  });
}
