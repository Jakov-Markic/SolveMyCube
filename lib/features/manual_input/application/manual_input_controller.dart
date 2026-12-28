import 'package:cube_core/cube_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Color;

import '../../scan/application/scan_session.dart';
import '../../solve/application/solve_service.dart';

enum PaintMode { threeD, twoD }

/// State of the manual-input screen: the cube being painted, the selected
/// paint colour, 3D/2D mode and the face shown in 2D. Both modes edit the
/// same [ScanSession], so they always stay in sync.
class ManualInputController extends ChangeNotifier {
  ManualInputController({ScanSession? session}) : _session = session ?? ScanSession.empty();

  ScanSession _session;
  Face _paint = Face.U;
  PaintMode _mode = PaintMode.threeD;
  Face _activeFace = Face.F;
  int? _lastPainted;

  ScanSession get session => _session;
  Face get paintFace => _paint;
  PaintMode get mode => _mode;
  Face get activeFace => _activeFace;

  /// The last sticker painted (drawn with a ring), if any.
  int? get lastPainted => _lastPainted;

  ValidationResult? get validation => _session.validate();

  /// Facelets named by validation errors, to highlight in both modes.
  Set<int> get invalidFacelets => {
    for (final error in validation?.errors ?? const <ValidationError>[]) ...error.facelets,
  };

  bool get canSolve => validation?.isValid ?? false;

  /// Plain text for the main button.
  String get solveLabel {
    final remaining = _session.remaining;
    if (remaining > 0) {
      return '$remaining sticker${remaining == 1 ? '' : 's'} left';
    }
    final error = validation?.errors.firstOrNull;
    if (error == null) return 'Solve';
    return 'Fix: ${SolveFailure.hint(error.type)}';
  }

  void selectPaint(Face face) => _set(() => _paint = face);

  void setMode(PaintMode mode) => _set(() => _mode = mode);

  void showFace(Face face) => _set(() => _activeFace = face);

  /// Paints facelet [index] with the selected colour. Centres stay as they
  /// are when tapped twice, so a mis-tap is easy to undo by repainting.
  void paint(int index) => _set(() {
    _session = _session.paint(index, _paint);
    _lastPainted = index;
  });

  void clear() => _set(() {
    _session = _session.cleared();
    _lastPainted = null;
  });

  void setPalette(Map<Face, Color> palette) => _set(() => _session = _session.withPalette(palette));

  void _set(VoidCallback change) {
    change();
    notifyListeners();
  }
}
