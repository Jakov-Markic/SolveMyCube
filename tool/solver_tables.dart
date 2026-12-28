// Builds every solver table ("the database"), checks it, and reports its
// size, build time and checksum, then benchmarks each solver.
//
//   dart run tool/solver_tables.dart            # report + 200-scramble benchmark
//   dart run tool/solver_tables.dart --solves 1000
//   dart run tool/solver_tables.dart --out build/solver_tables
//
// `--out` also writes each distance table packed at 4 bits per entry, which
// is how they would be shipped if building them on the phone ever became
// too slow. Today the app builds them at run time and ships none.
//
// For realistic speed numbers compile first:
//   dart compile exe tool/solver_tables.dart -o build/solver_tables
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cube_core/cube_core.dart';
import 'package:solve_my_cube/algorithms/kociemba/kociemba_solver.dart';
import 'package:solve_my_cube/algorithms/kociemba/kociemba_tables.dart';
import 'package:solve_my_cube/algorithms/methods/cfop_solver.dart';
import 'package:solve_my_cube/algorithms/methods/zz_solver.dart';
import 'package:solve_my_cube/algorithms/search/tables.dart';
import 'package:solve_my_cube/algorithms/thistlethwaite/thistlethwaite_solver.dart';
import 'package:solve_my_cube/algorithms/thistlethwaite/thistlethwaite_tables.dart';

void main(List<String> args) {
  final solves = _option(args, '--solves', '200');
  final outDir = _option(args, '--out', '');

  final builders = <String, Map<String, TypedData> Function()>{
    'kociemba': () => KociembaTables.instance.allTables,
    'thistlethwaite': () => ThistlethwaiteTables.instance.allTables,
    'cfop': () => CfopSolver.allTables,
    'zz': () => ZzSolver.allTables,
  };
  stdout.writeln('Solver tables');
  stdout.writeln('solver           build ms   memory KB   packed KB   checksum');
  var totalBytes = 0;
  for (final MapEntry(key: name, value: build) in builders.entries) {
    final clock = Stopwatch()..start();
    final tables = build();
    final ms = clock.elapsedMilliseconds;
    final bytes = tableBytes(tables.values);
    totalBytes += bytes;
    var packed = 0;
    var checksum = 0;
    for (final MapEntry(key: tableName, value: table) in tables.entries) {
      final list = table is Int8List ? table : (table as List<int>);
      checksum = (checksum * 31 + tableChecksum(list)) & 0xffffffff;
      if (table is Int8List) {
        // 4-bit packing needs distances 0..14; Thistlethwaite's last phase
        // reaches 15, so that table is stored at 1 byte per entry.
        final fits = _checkDistances(name, tableName, table) <= 14;
        final data = fits ? packDistances(table) : Uint8List.view(table.buffer);
        packed += data.length;
        if (outDir.isNotEmpty) {
          File('$outDir/$name.$tableName.bin')
            ..createSync(recursive: true)
            ..writeAsBytesSync(data);
        }
      } else {
        packed += table.lengthInBytes; // move tables are rebuilt, not shipped
      }
    }
    stdout.writeln(
      '${name.padRight(15)}${ms.toString().padLeft(10)}'
      '${(bytes ~/ 1024).toString().padLeft(12)}${(packed ~/ 1024).toString().padLeft(12)}'
      '   ${checksum.toRadixString(16).padLeft(8, '0')}',
    );
  }
  stdout.writeln('all solvers: ${(totalBytes / 1048576).toStringAsFixed(1)} MB in memory');

  stdout.writeln('\nBenchmark: $solves seeded 25-move scrambles per solver');
  final solvers = <Solver>[
    const KociembaSolver(),
    const ThistlethwaiteSolver(),
    const ZzSolver(),
    const CfopSolver(),
  ];
  for (final solver in solvers) {
    final random = Random(2026);
    final lengths = <int>[];
    final times = <int>[];
    var solved = 0;
    for (var i = 0; i < int.parse(solves); i++) {
      final state = CubeState.solved().applyAlgorithm(generateScramble(random, length: 25));
      final clock = Stopwatch()..start();
      final result = solver.solve(state);
      times.add(clock.elapsedMicroseconds);
      lengths.add(result.moves.length);
      if (state.applyAlgorithm(result.algorithm).isSolved) solved++;
    }
    times.sort();
    final n = lengths.length;
    stdout.writeln(
      '${solver.id.padRight(15)} solved $solved/$n  '
      'moves avg ${(lengths.reduce((a, b) => a + b) / n).toStringAsFixed(1)} max ${lengths.reduce(max)}  '
      'time median ${times[n ~/ 2] ~/ 1000} ms, p95 ${times[n * 95 ~/ 100] ~/ 1000} ms',
    );
    if (solved != n) exitCode = 1;
  }
}

/// A distance table must have its goal at 0 and distances below 20.
/// Returns the largest distance.
int _checkDistances(String solver, String name, Int8List table) {
  var zeros = 0;
  var maxDistance = 0;
  for (final d in table) {
    if (d == 0) zeros++;
    if (d > maxDistance) maxDistance = d;
  }
  if (zeros == 0 || maxDistance >= 20) {
    stderr.writeln('$solver.$name: bad table (goals $zeros, max distance $maxDistance)');
    exitCode = 1;
  }
  return maxDistance;
}

String _option(List<String> args, String name, String fallback) {
  final i = args.indexOf(name);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : fallback;
}
