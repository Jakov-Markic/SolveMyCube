import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';

import '../features/settings/application/settings_controller.dart';
import '../features/solve/application/solve_service.dart';

/// App-wide services, handed down the tree instead of globals.
class AppServices {
  const AppServices({
    required this.settings,
    this.cameras = const [],
    this.solveService = const SolveService(),
  });

  final SettingsController settings;

  /// Cameras found at start-up; empty when there is none or permission was
  /// denied.
  final List<CameraDescription> cameras;

  final SolveService solveService;

  bool get hasCamera => cameras.isNotEmpty;

  /// The back camera if there is one, else the first camera.
  CameraDescription? get preferredCamera {
    for (final camera in cameras) {
      if (camera.lensDirection == CameraLensDirection.back) return camera;
    }
    return cameras.isEmpty ? null : cameras.first;
  }
}

/// Makes [AppServices] available to every screen
/// (`AppScope.of(context).settings`).
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.services, required super.child});

  final AppServices services;

  static AppServices of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope above this context');
    return scope!.services;
  }

  /// Like [of] but without subscribing; safe in `initState`.
  static AppServices read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope above this context');
    return scope!.services;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => services != oldWidget.services;
}
