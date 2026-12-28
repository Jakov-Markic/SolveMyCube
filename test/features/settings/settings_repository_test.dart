import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:solve_my_cube/features/settings/application/settings_controller.dart';
import 'package:solve_my_cube/features/settings/data/settings_repository.dart';

Future<SharedPrefsSettingsRepository> _repo(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPrefsSettingsRepository(await SharedPreferences.getInstance());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('defaults: system theme, Roboto, CFOP, no camera debug', () async {
    final s = (await _repo({})).load();
    expect(s.themeMode, ThemeMode.system);
    expect(s.fontFamily, 'Roboto');
    expect(s.solver, SolverChoice.cfop);
    expect(s.cameraDebug, isFalse);
  });

  test('saves and reloads every value', () async {
    final repo = await _repo({});
    await repo.save(
      const AppSettings(themeMode: ThemeMode.dark, fontFamily: 'Courier', cameraDebug: true),
    );
    final s = repo.load();
    expect(s.themeMode, ThemeMode.dark);
    expect(s.fontFamily, 'Courier');
    expect(s.cameraDebug, isTrue);
  });

  group('migration of old stored values', () {
    test('old dark/light theme values still load', () async {
      expect((await _repo({'theme_mode': 'dark'})).load().themeMode, ThemeMode.dark);
      expect((await _repo({'theme_mode': 'light'})).load().themeMode, ThemeMode.light);
      expect((await _repo({'theme_mode': 'system'})).load().themeMode, ThemeMode.system);
    });

    test('old upper-case names load, unknown names become cfop', () async {
      expect((await _repo({'algorithm': 'CFOP'})).load().solver, SolverChoice.cfop);
      expect(
        (await _repo({'algorithm': 'Thistlethwaite'})).load().solver,
        SolverChoice.thistlethwaite,
      );
      expect((await _repo({'algorithm': 'Kociemba'})).load().solver, SolverChoice.kociemba);
      expect((await _repo({'algorithm': 'Roux'})).load().solver, SolverChoice.cfop);
    });
  });

  test('controller notifies and persists every change', () async {
    final repo = InMemorySettingsRepository();
    final controller = SettingsController(repo);
    var notified = 0;
    controller.addListener(() => notified++);

    await controller.setThemeMode(ThemeMode.light);
    await controller.setSolver(SolverChoice.kociemba);

    expect(notified, 2);
    expect(repo.load().themeMode, ThemeMode.light);
    expect(repo.load().solver, SolverChoice.kociemba);
  });
}
