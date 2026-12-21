import 'package:cube_core/cube_core.dart';
import 'package:test/test.dart';

void main() {
  test('popular puzzles are 3×3, 2×2, 4×4 and Pyraminx, in that order', () {
    expect(PuzzleCatalog.popular.map((e) => e.kind.id), ['nxn-3', 'nxn-2', 'nxn-4', 'pyraminx-3']);
  });

  test('cube family runs 2×2 to 11×11 in order', () {
    expect(PuzzleCatalog.cubes.members, [for (var n = 2; n <= 11; n++) NxN(n)]);
    expect(PuzzleCatalog.cubes.indexOf(const NxN(3)), 1);
  });

  test('only the 3×3 is ready; every puzzle can be viewed', () {
    expect(PuzzleCatalog.ready.map((e) => e.kind), [const NxN(3)]);
    for (final entry in PuzzleCatalog.all) {
      expect(entry.can(PuzzleCapability.view), isTrue);
    }
  });

  test('ids are unique and round-trip through byId', () {
    final ids = PuzzleCatalog.all.map((e) => e.kind.id).toList();
    expect(ids.toSet().length, ids.length);
    for (final id in ids) {
      expect(PuzzleCatalog.byId(id)!.kind.id, id);
    }
  });

  test('every family member is in the catalogue with that family', () {
    for (final entry in PuzzleCatalog.all) {
      expect(entry.family.members, contains(entry.kind));
    }
  });
}
