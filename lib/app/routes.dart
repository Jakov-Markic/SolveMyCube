import 'package:cube_core/cube_core.dart';
import 'package:flutter/material.dart';

import '../core/app_error.dart';
import '../features/manual_input/presentation/manual_input_page.dart';
import '../features/picker/presentation/picker_page.dart';
import '../features/preview/presentation/preview_page.dart';
import '../features/scan/application/scan_session.dart';
import '../features/scan/presentation/camera_page.dart';
import '../features/scan/presentation/review_page.dart';
import '../features/settings/presentation/settings_page.dart';
import '../features/solve/presentation/notation_sheet.dart';
import '../features/solve/presentation/solution_page.dart';
import 'app_scope.dart';

/// Every navigation in the app, with typed arguments. Route names make
/// the stack readable in DevTools and tests.
abstract final class AppRoutes {
  static Future<void> _push(BuildContext context, String name, Widget page) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          settings: RouteSettings(name: name),
          builder: (_) => page,
        ),
      );

  static Future<void> picker(BuildContext context) => _push(context, '/picker', const PickerPage());

  static Future<void> preview(BuildContext context, PuzzleKind kind) =>
      _push(context, '/preview/${kind.id}', PreviewPage(initialKind: kind));

  /// Opens the camera, or explains that there is none.
  static Future<void> scan(BuildContext context) async {
    final camera = AppScope.of(context).preferredCamera;
    if (camera == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(AppError.cameraUnavailable.message)));
      return;
    }
    await _push(context, '/scan', PageCamera(camera: camera));
  }

  static Future<void> manualInput(BuildContext context, {ScanSession? session}) =>
      _push(context, '/manual', ManualInputPage(initialSession: session));

  static Future<void> review(BuildContext context, ScanSession session) =>
      _push(context, '/review', ReviewPage(session: session));

  static Future<void> solution(BuildContext context, CubeState state) =>
      _push(context, '/solution', SolutionPage(initialState: state));

  /// Settings as its own route, scrolled to the highlighted solver box
  /// ("Change in Settings" link). Back returns to where the link was.
  static Future<void> solverSettings(BuildContext context) =>
      _push(context, '/settings/solver', const SettingsPage(highlightSolver: true));

  static Future<void> notation(BuildContext context, {String? currentMove}) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => NotationSheet(currentMove: currentMove),
      );
}
