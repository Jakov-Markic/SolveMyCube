import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show ThemeMode;

import '../data/settings_repository.dart';

/// Holds the current [AppSettings] and persists every change. The app
/// rebuilds its theme by listening to it.
class SettingsController extends ChangeNotifier {
  SettingsController(this._repository) : _settings = _repository.load();

  final SettingsRepository _repository;
  AppSettings _settings;

  AppSettings get settings => _settings;

  Future<void> setThemeMode(ThemeMode mode) => _update(_settings.copyWith(themeMode: mode));

  Future<void> setFontFamily(String family) => _update(_settings.copyWith(fontFamily: family));

  /// Ignores solvers that are not available yet.
  Future<void> setSolver(SolverChoice solver) async {
    if (!solver.isAvailable) return;
    await _update(_settings.copyWith(solver: solver));
  }

  Future<void> setCameraDebug(bool enabled) => _update(_settings.copyWith(cameraDebug: enabled));

  Future<void> _update(AppSettings next) async {
    _settings = next;
    notifyListeners();
    await _repository.save(next);
  }
}
