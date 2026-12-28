import 'dart:developer' as developer;

/// Debug logging for code that must stay free of Flutter imports
/// (solvers, cube model). Output goes to the DevTools/IDE log, not stdout,
/// and is a no-op in release builds because asserts are stripped there.
void logDebug(String message, {String name = 'solve_my_cube'}) {
  assert(() {
    developer.log(message, name: name);
    return true;
  }());
}
