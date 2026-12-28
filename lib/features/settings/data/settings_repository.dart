import 'package:flutter/material.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

/// Solvers the user can choose in Settings. The order is the order shown.
enum SolverChoice {
  cfop(
    'cfop',
    'CFOP',
    'CFOP · learn the method',
    'Cross → 4 F2L pairs → OLL → PLL, like speedcubers. About 55–60 moves.',
  ),
  zz(
    'zz',
    'ZZ',
    'ZZ · edges first',
    'EOLine → left and right blocks with R, U, L → last layer. About 50 moves.',
  ),
  beginner(
    'beginner',
    'Beginner',
    'Beginner · layer by layer',
    'Bottom cross, corners, middle edges, then the top. Simple steps, many moves.',
  ),
  kociemba(
    'kociemba',
    'Kociemba',
    'Shortest · Kociemba',
    'About 20 moves. Best when you just want it solved.',
  ),
  thistlethwaite(
    'thistlethwaite',
    'Thistlethwaite',
    'Thistlethwaite · 4 phases',
    'About 31 moves in 4 phases, each with fewer kinds of turns.',
  );

  const SolverChoice(this.id, this.shortName, this.title, this.subtitle);

  /// Stored value and `Solver.id`.
  final String id;

  /// Short label for the closed Settings dropdown.
  final String shortName;
  final String title;
  final String subtitle;

  /// Every solver works now; kept so the Settings list can still show
  /// future solvers as "soon".
  bool get isAvailable => true;

  /// Reads a stored value; also accepts the old upper-case names (`CFOP`).
  static SolverChoice parse(String? value) {
    final id = value?.toLowerCase();
    return SolverChoice.values.firstWhere((c) => c.id == id && c.isAvailable, orElse: () => cfop);
  }
}

/// User preferences. Immutable; change with [copyWith].
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.fontFamily = defaultFont,
    this.solver = SolverChoice.cfop,
    this.cameraDebug = false,
  });

  static const String defaultFont = 'Roboto';

  final ThemeMode themeMode;
  final String fontFamily;
  final SolverChoice solver;
  final bool cameraDebug;

  AppSettings copyWith({
    ThemeMode? themeMode,
    String? fontFamily,
    SolverChoice? solver,
    bool? cameraDebug,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    fontFamily: fontFamily ?? this.fontFamily,
    solver: solver ?? this.solver,
    cameraDebug: cameraDebug ?? this.cameraDebug,
  );
}

/// The only place that reads or writes stored settings.
abstract interface class SettingsRepository {
  AppSettings load();
  Future<void> save(AppSettings settings);
}

/// [SettingsRepository] on SharedPreferences. Key names are a shared
/// contract (see solve_my_cube/CLAUDE.md); old values are migrated on load.
class SharedPrefsSettingsRepository implements SettingsRepository {
  SharedPrefsSettingsRepository(this._prefs);

  final SharedPreferences _prefs;

  static const String themeKey = 'theme_mode';
  static const String fontKey = 'font_family';
  static const String algorithmKey = 'algorithm';
  static const String cameraDebugKey = 'camera_debug_mode';

  @override
  AppSettings load() => AppSettings(
    themeMode: parseThemeMode(_prefs.getString(themeKey)),
    fontFamily: _prefs.getString(fontKey) ?? AppSettings.defaultFont,
    solver: SolverChoice.parse(_prefs.getString(algorithmKey)),
    cameraDebug: _prefs.getBool(cameraDebugKey) ?? false,
  );

  @override
  Future<void> save(AppSettings settings) async {
    await _prefs.setString(themeKey, settings.themeMode.name);
    await _prefs.setString(fontKey, settings.fontFamily);
    await _prefs.setString(algorithmKey, settings.solver.id);
    await _prefs.setBool(cameraDebugKey, settings.cameraDebug);
  }

  /// `system|light|dark`; anything else (or nothing) means system.
  /// Old builds stored only `dark|light`, which parse unchanged.
  static ThemeMode parseThemeMode(String? value) => switch (value) {
    'dark' => ThemeMode.dark,
    'light' => ThemeMode.light,
    _ => ThemeMode.system,
  };
}

/// In-memory repository for tests and previews.
class InMemorySettingsRepository implements SettingsRepository {
  InMemorySettingsRepository([this._settings = const AppSettings()]);

  AppSettings _settings;

  @override
  AppSettings load() => _settings;

  @override
  Future<void> save(AppSettings settings) async => _settings = settings;
}
