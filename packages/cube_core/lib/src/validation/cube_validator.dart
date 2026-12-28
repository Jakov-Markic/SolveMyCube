import '../model/cube_state.dart';
import '../model/face.dart';
import '../model/geometry.dart';

/// What is wrong with a cube, in the order [CubeValidator] checks.
enum ValidationErrorType {
  /// Two face centres show the same colour.
  duplicateCentres,

  /// A colour does not appear exactly 9 times.
  wrongColourCount,

  /// A corner or edge shows a colour combination no real piece has
  /// (for example two opposite colours, or the same colour twice).
  impossiblePiece,

  /// The same piece appears twice.
  duplicatePiece,

  /// A single corner is twisted (corner twist sum is not 0 mod 3).
  cornerTwist,

  /// A single edge is flipped (edge flip sum is odd).
  edgeFlip,

  /// Exactly two pieces are swapped (corner and edge parity differ).
  permutationParity,
}

class ValidationError {
  const ValidationError(this.type, this.facelets, [this.colour]);

  final ValidationErrorType type;

  /// Flat facelet indices to highlight (see [CubeGeometry.index]); empty
  /// when the problem is not tied to particular stickers.
  final List<int> facelets;

  /// The colour concerned, for [ValidationErrorType.wrongColourCount].
  final Face? colour;

  @override
  String toString() =>
      'ValidationError(${type.name}, $facelets'
      '${colour == null ? '' : ', ${colour!.name}'})';
}

class ValidationResult {
  const ValidationResult(this.errors);

  final List<ValidationError> errors;

  bool get isValid => errors.isEmpty;
}

/// Checks that a 3×3 [CubeState] is a position reachable by legal moves.
///
/// Colours are judged relative to the centres, so a cube scanned in any
/// orientation validates. Checks stop at the first failing stage because
/// later checks are meaningless on a cube with impossible pieces.
class CubeValidator {
  const CubeValidator();

  ValidationResult validate(CubeState state) {
    if (state.size != 3) {
      throw UnsupportedError('Only 3×3 validation is implemented');
    }
    final geometry = CubeGeometry.of(3);

    // 1. Centres.
    final centreOf = <Face, Face>{}; // colour → face whose centre shows it
    final centreErrors = <int>[];
    for (final face in Face.values) {
      final i = geometry.index(face, 1, 1);
      final colour = state.facelets[i];
      if (centreOf.containsKey(colour)) {
        centreErrors
          ..add(geometry.index(centreOf[colour]!, 1, 1))
          ..add(i);
      } else {
        centreOf[colour] = face;
      }
    }
    if (centreErrors.isNotEmpty) {
      return ValidationResult([
        ValidationError(ValidationErrorType.duplicateCentres, centreErrors),
      ]);
    }

    // 2. Colour counts.
    final countErrors = <ValidationError>[];
    for (final colour in Face.values) {
      final where = [
        for (var i = 0; i < state.facelets.length; i++)
          if (state.facelets[i] == colour) i,
      ];
      if (where.length != 9) {
        countErrors.add(
          ValidationError(
            ValidationErrorType.wrongColourCount,
            where.length > 9 ? where : const [],
            colour,
          ),
        );
      }
    }
    if (countErrors.isNotEmpty) return ValidationResult(countErrors);

    // Express every sticker as "the face it belongs to", via the centres.
    final home = [for (final colour in state.facelets) centreOf[colour]!];

    // 3. Pieces.
    final pieceErrors = <ValidationError>[];
    final cornerPieces = <int>[]; // solved slot index of the piece in slot k
    final edgePieces = <int>[];
    for (final (slots, out) in [(_corners, cornerPieces), (_edges, edgePieces)]) {
      final slotOfPiece = <int, List<int>>{};
      for (final slot in slots) {
        final piece = _pieceIndex(slots, {for (final i in slot) home[i]});
        if (piece < 0) {
          pieceErrors.add(ValidationError(ValidationErrorType.impossiblePiece, slot));
          continue;
        }
        final previous = slotOfPiece[piece];
        if (previous != null) {
          pieceErrors.add(
            ValidationError(ValidationErrorType.duplicatePiece, [...previous, ...slot]),
          );
        }
        slotOfPiece[piece] = slot;
        out.add(piece);
      }
    }
    if (pieceErrors.isNotEmpty) return ValidationResult(pieceErrors);

    // 4. Twist, flip and parity.
    final errors = <ValidationError>[];
    var twist = 0, flip = 0;

    for (var i = 0; i < _edges.length; i++) {
      // A corner slot's [0] is its U/D sticker: count how far the piece's U/D
      // colour has turned clockwise from it.
      if (i < _corners.length) {
        twist += _corners[i].indexWhere((f) => home[f] == Face.U || home[f] == Face.D);
      }
      // An edge slot's [0] is its reference sticker (U/D, else F/B).
      if (!_isReferenceColour(home[_edges[i][0]], home[_edges[i][1]])) flip++;
    }
    if (twist % 3 != 0) {
      errors.add(
        ValidationError(ValidationErrorType.cornerTwist, [for (final slot in _corners) ...slot]),
      );
    }
    if (flip.isOdd) {
      errors.add(
        ValidationError(ValidationErrorType.edgeFlip, [for (final slot in _edges) ...slot]),
      );
    }

    if (_isOdd(cornerPieces) != _isOdd(edgePieces)) {
      errors.add(const ValidationError(ValidationErrorType.permutationParity, []));
    }
    return ValidationResult(errors);
  }

  /// Corner slots as facelet triples, U/D sticker first, then clockwise as
  /// seen from outside the corner.
  static final List<List<int>> _corners = _slots(3);

  /// Edge slots as facelet pairs, reference sticker (U/D, else F/B) first.
  static final List<List<int>> _edges = _slots(2);

  static List<List<int>> _slots(int stickers) {
    final geometry = CubeGeometry.of(3);
    final byCubie = <Vec3, List<int>>{};
    for (var i = 0; i < geometry.faceletCount; i++) {
      byCubie.putIfAbsent(geometry.cubieOf(i), () => []).add(i);
    }
    final slots = <List<int>>[];
    for (final facelets in byCubie.values) {
      if (facelets.length != stickers) continue;
      facelets.sort((a, b) => _rank(geometry.faceOf(a)) - _rank(geometry.faceOf(b)));
      if (stickers == 3) {
        // Clockwise seen from outside ⇔ (n0 × n1) · n2 == -1.
        final n = [for (final i in facelets) geometry.normalOf(i)];
        if (dot(cross(n[0], n[1]), n[2]) != -1) {
          facelets.insert(1, facelets.removeAt(2));
        }
      }
      slots.add(facelets);
    }
    return slots;
  }

  /// Sort key putting U/D first, then F/B, then R/L.
  static int _rank(Face face) => switch (face) {
    Face.U || Face.D => 0,
    Face.F || Face.B => 1,
    Face.R || Face.L => 2,
  };

  /// For an edge whose colours are [a] (on the reference sticker) and [b]:
  /// is [a] the piece's own reference colour?
  static bool _isReferenceColour(Face a, Face b) => _rank(a) <= _rank(b);

  /// Index of the solved slot whose home faces equal [colours], or -1.
  static int _pieceIndex(List<List<int>> slots, Set<Face> colours) {
    final geometry = CubeGeometry.of(3);
    for (var k = 0; k < slots.length; k++) {
      final faces = {for (final i in slots[k]) geometry.faceOf(i)};
      if (faces.length == colours.length && faces.containsAll(colours)) {
        return k;
      }
    }
    return -1;
  }

  static bool _isOdd(List<int> permutation) {
    final visited = List<bool>.filled(permutation.length, false);
    var transpositions = 0;
    for (var start = 0; start < permutation.length; start++) {
      if (visited[start]) continue;
      var length = 0;
      for (var i = start; !visited[i]; i = permutation[i]) {
        visited[i] = true;
        length++;
      }
      transpositions += length - 1;
    }
    return transpositions.isOdd;
  }
}
