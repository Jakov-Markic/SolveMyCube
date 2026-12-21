import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/app_scope.dart';
import 'core/log.dart';
import 'features/settings/application/settings_controller.dart';
import 'features/settings/data/settings_repository.dart';

/// Bootstrap only: load settings, find cameras, start the app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final settings = SettingsController(SharedPrefsSettingsRepository(prefs));
  runApp(
    SolveMyCubeApp(
      services: AppServices(settings: settings, cameras: await _findCameras()),
    ),
  );
}

/// Asks for camera permission and lists cameras. Returns an empty list when
/// there is no camera or permission was denied; the app then offers manual
/// input instead of crashing.
Future<List<CameraDescription>> _findCameras() async {
  try {
    await Permission.camera.request();
    return await availableCameras();
  } on Object catch (error) {
    logDebug('No camera available: $error');
    return const [];
  }
}
