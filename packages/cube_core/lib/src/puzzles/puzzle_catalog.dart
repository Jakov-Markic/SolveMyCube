import 'puzzle_kind.dart';

/// What the app can do with a puzzle today.
enum PuzzleCapability { view, manualInput, scan, solve }

/// A group of related puzzles, in the order the family switcher shows them
/// (for example 2×2 … 11×11, or Kilominx ↔ Megaminx).
class PuzzleFamily {
  const PuzzleFamily(this.name, this.caption, this.members);

  final String name;

  /// One line under the switcher, for example `N×N family · 2×2 – 11×11`.
  final String caption;

  final List<PuzzleKind> members;

  int indexOf(PuzzleKind kind) => members.indexOf(kind);
}

/// One catalogue entry.
class PuzzleEntry {
  const PuzzleEntry({
    required this.kind,
    required this.family,
    this.isPopular = false,
    this.capabilities = const {PuzzleCapability.view},
  });

  final PuzzleKind kind;
  final PuzzleFamily family;
  final bool isPopular;
  final Set<PuzzleCapability> capabilities;

  /// Ready = it can be entered and solved, not only looked at.
  bool get isReady => capabilities.contains(PuzzleCapability.solve);

  bool can(PuzzleCapability capability) => capabilities.contains(capability);
}

/// The single list of puzzles. Screens read it; they never hard-code one.
abstract final class PuzzleCatalog {
  static const List<int> cubeSizes = [2, 3, 4, 5, 6, 7, 8, 9, 10, 11];

  static final PuzzleFamily cubes = PuzzleFamily('N×N', 'N×N family · 2×2 – 11×11', [
    for (final n in cubeSizes) NxN(n),
  ]);

  static const PuzzleFamily pyraminxes = PuzzleFamily('Pyraminx', 'Pyraminx family', [
    Pyraminx(3),
    Pyraminx(4),
  ]);

  static const PuzzleFamily minxes = PuzzleFamily('Minx', 'Dodecahedron family', [
    Minx(MinxVariant.kilo),
    Minx(MinxVariant.mega),
  ]);

  static const PuzzleFamily skewbs = PuzzleFamily('Skewb', 'Skewb', [Skewb()]);

  static const Set<PuzzleCapability> _everything = {
    PuzzleCapability.view,
    PuzzleCapability.manualInput,
    PuzzleCapability.scan,
    PuzzleCapability.solve,
  };

  /// Popular puzzles, in Home order.
  static const List<PuzzleKind> _popular = [NxN(3), NxN(2), NxN(4), Pyraminx(3)];

  static final List<PuzzleEntry> all = [
    for (final family in [cubes, pyraminxes, minxes, skewbs])
      for (final kind in family.members)
        PuzzleEntry(
          kind: kind,
          family: family,
          isPopular: _popular.contains(kind),
          capabilities: kind == const NxN(3) ? _everything : const {PuzzleCapability.view},
        ),
  ];

  /// The four Home puzzles, in [_popular] order.
  static List<PuzzleEntry> get popular => [for (final kind in _popular) entryFor(kind)];

  static List<PuzzleEntry> get ready => all.where((e) => e.isReady).toList();

  static PuzzleEntry entryFor(PuzzleKind kind) => all.firstWhere(
    (entry) => entry.kind == kind,
    orElse: () => throw ArgumentError.value(kind, 'kind', 'not in catalogue'),
  );

  static PuzzleEntry? byId(String id) {
    for (final entry in all) {
      if (entry.kind.id == id) return entry;
    }
    return null;
  }
}
