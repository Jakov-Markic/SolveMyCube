/// Barrel library for the 3×3 solvers. The search-based solvers
/// (`kociemba/`, `thistlethwaite/`, `methods/`, `search/`) are pure Dart:
/// they must not import Flutter, so they run in isolates and in `tool/`.
library;

export 'cfop/cfop.dart';
export 'kociemba/kociemba_solver.dart';
export 'rubik_cube.dart';
export 'thistlethwaite/thistlethwaite_solver.dart';
