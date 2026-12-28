import 'dart:typed_data';

import 'cubie_cube.dart';
import 'tables.dart';

/// Piece-based search used by the human methods (CFOP, ZZ): "put these
/// pieces home, keep those home, using only these turns".
///
/// A [PieceGroup] tracks a few pieces (where each one is and how it is
/// turned) and owns an exact distance table for getting all of them home.
/// [PieceSearch] runs IDA* with the largest group distance as the lower
/// bound, so the moves found for a stage are as few as possible.

/// A tracked piece: a corner or an edge, by its Kociemba number.
class Piece {
  const Piece.corner(this.id) : isCorner = true;
  const Piece.edge(this.id) : isCorner = false;

  final int id;
  final bool isCorner;
}

/// Where tracked pieces go under each face turn: `value = slot * 3 + twist`
/// for corners and `slot * 2 + flip` for edges (24 values each).
class _PieceMoves {
  _PieceMoves() {
    for (var m = 0; m < 18; m++) {
      final move = CubieCube.faceTurns[m];
      for (var i = 0; i < cornerCount; i++) {
        final from = move.cp[i]; // the piece in slot `from` moves to slot i
        for (var o = 0; o < 3; o++) {
          corner[m * 24 + from * 3 + o] = i * 3 + (o + move.co[i]) % 3;
        }
      }
      for (var i = 0; i < edgeCount; i++) {
        final from = move.ep[i];
        for (var o = 0; o < 2; o++) {
          edge[m * 24 + from * 2 + o] = i * 2 + (o + move.eo[i]) % 2;
        }
      }
    }
  }

  static final _PieceMoves instance = _PieceMoves();

  final Uint8List corner = Uint8List(18 * 24);
  final Uint8List edge = Uint8List(18 * 24);

  int apply(Piece p, int value, int m) =>
      p.isCorner ? corner[m * 24 + value] : edge[m * 24 + value];
}

/// The value of [piece] in [cube] (see [_PieceMoves]).
int pieceValue(CubieCube cube, Piece piece) {
  if (piece.isCorner) {
    final slot = cube.cp.indexOf(piece.id);
    return slot * 3 + cube.co[slot];
  }
  final slot = cube.ep.indexOf(piece.id);
  return slot * 2 + cube.eo[slot];
}

/// A set of pieces with an exact distance table for solving all of them
/// with [moves]. When [ignoreEdgeFlip] is set (the move set never flips
/// edges, as in ZZ after EOLine) edges are tracked by slot only, which
/// halves the table per edge.
class PieceGroup {
  PieceGroup(this.pieces, this.moves, {this.ignoreEdgeFlip = false}) {
    _radix = [for (final p in pieces) p.isCorner || !ignoreEdgeFlip ? 24 : 12];
    _goal = encode([for (final p in pieces) _home(p)]);
    final size = _radix.fold(1, (a, b) => a * b);
    final values = List.filled(pieces.length, 0);
    distances = buildDistanceTable(size, moves.length, [_goal], (state, m) {
      _decode(state, values);
      for (var i = 0; i < pieces.length; i++) {
        values[i] = _move(i, values[i], moves[m]);
      }
      return encode(values);
    });
  }

  final List<Piece> pieces;

  /// Face turns allowed while building the table (indices into
  /// [faceTurnTokens]).
  final List<int> moves;
  final bool ignoreEdgeFlip;

  late final Int8List distances;
  late final List<int> _radix;
  late final int _goal;

  int _home(Piece p) => p.isCorner ? p.id * 3 : (ignoreEdgeFlip ? p.id : p.id * 2);

  /// Applies face turn [m] to the value of the piece at [index].
  int _move(int index, int value, int m) {
    final p = pieces[index];
    if (_radix[index] == 12) return _PieceMoves.instance.edge[m * 24 + value * 2] ~/ 2;
    return _PieceMoves.instance.apply(p, value, m);
  }

  /// Converts full values (with flip) to this group's values.
  int valueOf(int index, int fullValue) => _radix[index] == 12 ? fullValue ~/ 2 : fullValue;

  int encode(List<int> values) {
    var s = 0;
    for (var i = 0; i < values.length; i++) {
      s = s * _radix[i] + values[i];
    }
    return s;
  }

  void _decode(int state, List<int> out) {
    for (var i = out.length - 1; i >= 0; i--) {
      out[i] = state % _radix[i];
      state ~/= _radix[i];
    }
  }

  /// Distance of [cube] from having all pieces home, using [moves].
  int distanceOf(CubieCube cube) =>
      distances[encode([
        for (var i = 0; i < pieces.length; i++) valueOf(i, pieceValue(cube, pieces[i])),
      ])];
}

/// IDA* over groups: finds the fewest [moves] that bring every group in
/// [groups] to distance 0. A group's table must have been built with a
/// move set that contains [moves], so its distances are lower bounds.
class PieceSearch {
  PieceSearch(this.groups, this.moves, {this.maxDepth = 20, this.nodeLimit = 20000000});

  final List<PieceGroup> groups;
  final List<int> moves;
  final int maxDepth;

  /// Gives up (returns null) after this many visited positions.
  final int nodeLimit;

  late List<List<int>> _values; // [group][piece] in full form
  final List<int> _path = [];
  int _nodes = 0;

  /// The moves (indices into [faceTurnTokens]) or null if none was found
  /// within [maxDepth] or [nodeLimit].
  List<int>? solve(CubieCube cube, {int lastFace = -1}) {
    _values = [
      for (final g in groups) [for (final p in g.pieces) pieceValue(cube, p)],
    ];
    _nodes = 0;
    for (var depth = _bound(); depth <= maxDepth; depth++) {
      _path.clear();
      if (_search(depth, lastFace)) return List.of(_path);
      if (_nodes > nodeLimit) return null;
    }
    return null;
  }

  int _bound() {
    var h = 0;
    for (var g = 0; g < groups.length; g++) {
      final group = groups[g];
      final v = _values[g];
      var s = 0;
      for (var i = 0; i < v.length; i++) {
        s = s * group._radix[i] + group.valueOf(i, v[i]);
      }
      final d = group.distances[s];
      if (d > h) h = d;
    }
    return h;
  }

  bool _search(int depthLeft, int lastFace) {
    final h = _bound();
    if (h == 0) return true;
    if (h > depthLeft || ++_nodes > nodeLimit) return false;
    for (final m in moves) {
      final face = m ~/ 3;
      // Never turn the same face twice in a row, and turn opposite faces
      // in one fixed order (U before D, R before L, F before B).
      if (face == lastFace || face == lastFace - 3) continue;
      final saved = [for (final v in _values) List.of(v)];
      for (var g = 0; g < groups.length; g++) {
        final v = _values[g];
        for (var i = 0; i < v.length; i++) {
          v[i] = _PieceMoves.instance.apply(groups[g].pieces[i], v[i], m);
        }
      }
      _path.add(m);
      if (_search(depthLeft - 1, face)) return true;
      _path.removeLast();
      _values = saved;
    }
    return false;
  }
}
