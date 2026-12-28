import 'dart:typed_data';

/// Search tables ("the database"): move tables say where a coordinate goes
/// after each move; distance tables say how many moves a coordinate is from
/// the goal. All are built here from the move definitions, so nothing has
/// to be downloaded or shipped; [packDistances] halves their size when they
/// are stored.

/// Builds a move table: `table[c * moves + m]` is coordinate [c] after move
/// [m]. [next] computes one entry.
Uint16List buildMoveTable(int size, int moves, int Function(int c, int m) next) {
  final table = Uint16List(size * moves);
  for (var c = 0; c < size; c++) {
    for (var m = 0; m < moves; m++) {
      table[c * moves + m] = next(c, m);
    }
  }
  return table;
}

/// Breadth-first search from [goals] over [size] states. [next] gives the
/// state after move `m` (0 ≤ m < [moves]); the move set must be closed under
/// inverses, so distance to the goal equals distance from it. Unreachable
/// states keep -1. Each entry is an exact move count, so a search can
/// walk straight down to 0.
Int8List buildDistanceTable(
  int size,
  int moves,
  Iterable<int> goals,
  int Function(int state, int m) next,
) {
  final table = Int8List(size)..fillRange(0, size, -1);
  var frontier = <int>[];
  for (final goal in goals) {
    if (table[goal] < 0) {
      table[goal] = 0;
      frontier.add(goal);
    }
  }
  var depth = 0;
  while (frontier.isNotEmpty) {
    depth++;
    final nextFrontier = <int>[];
    for (final state in frontier) {
      for (var m = 0; m < moves; m++) {
        final n = next(state, m);
        if (table[n] < 0) {
          table[n] = depth;
          nextFrontier.add(n);
        }
      }
    }
    frontier = nextFrontier;
  }
  return table;
}

/// Distance table over the product of two coordinates `a * sizeB + b`,
/// each with its own move table using the same move numbering.
Int8List buildProductDistanceTable(
  int sizeA,
  int sizeB,
  int moves,
  List<int> moveA,
  List<int> moveB,
  Iterable<int> goals,
) => buildDistanceTable(sizeA * sizeB, moves, goals, (state, m) {
  final a = state ~/ sizeB;
  final b = state - a * sizeB;
  return moveA[a * moves + m] * sizeB + moveB[b * moves + m];
});

/// Packs a distance table into 4 bits per entry (distances must be 0..14;
/// unreachable entries become 15). Used to store tables at half size.
Uint8List packDistances(Int8List table) {
  final out = Uint8List((table.length + 1) ~/ 2);
  for (var i = 0; i < table.length; i++) {
    final v = table[i] < 0 ? 15 : table[i];
    out[i >> 1] |= (i.isEven ? v : v << 4);
  }
  return out;
}

/// Inverse of [packDistances].
Int8List unpackDistances(Uint8List packed, int length) {
  final out = Int8List(length);
  for (var i = 0; i < length; i++) {
    final v = (packed[i >> 1] >> (i.isEven ? 0 : 4)) & 15;
    out[i] = v == 15 ? -1 : v;
  }
  return out;
}

/// A simple checksum (FNV-1a) so tests and the table tool can confirm a
/// table is identical wherever it was built.
int tableChecksum(List<int> table) {
  var hash = 0x811c9dc5;
  for (final v in table) {
    hash = ((hash ^ (v & 0xff)) * 0x01000193) & 0xffffffff;
  }
  return hash;
}

/// Total bytes of a set of typed tables (for size reports).
int tableBytes(Iterable<TypedData> tables) => tables.fold(0, (sum, t) => sum + t.lengthInBytes);
