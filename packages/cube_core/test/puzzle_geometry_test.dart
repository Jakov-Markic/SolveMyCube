import 'package:cube_core/cube_core.dart';
import 'package:test/test.dart';

void main() {
  group('cube mesh', () {
    for (final n in [2, 3, 4, 7, 11]) {
      test('$n×$n has n·n·6 stickers, one per facelet, in order', () {
        final g = PuzzleGeometry.of(NxN(n));
        expect(g.stickers.length, 6 * n * n);
        expect(g.backings.length, 6 * n * n);
        for (var i = 0; i < g.stickers.length; i++) {
          expect(g.stickers[i].facelet, i);
        }
      });
    }

    test('sticker colour slot is the face the facelet lies on', () {
      final g = PuzzleGeometry.of(const NxN(3));
      final cube = CubeGeometry.of(3);
      for (final s in g.stickers) {
        expect(s.colorSlot, cube.faceOf(s.facelet).index);
      }
    });

    test('sticker centres match CubeGeometry facelet positions', () {
      final g = PuzzleGeometry.of(const NxN(4));
      final cube = CubeGeometry.of(4);
      for (final s in g.stickers) {
        final (x, y, z) = cube.positions[s.facelet];
        final expected = Vec3d(x / 4, y / 4, z / 4);
        expect((s.centre - expected).length, lessThan(1e-9));
      }
    });
  });

  group('every puzzle', () {
    for (final entry in PuzzleCatalog.all) {
      test('${entry.kind.id}: normals are unit and point outward', () {
        final g = PuzzleGeometry.of(entry.kind);
        expect(g.stickers, isNotEmpty);
        for (final p in [...g.body, ...g.stickers]) {
          expect(p.normal.length, closeTo(1, 1e-9));
          expect(p.normal.dot(p.centre), greaterThan(0));
          // Every vertex lies in the polygon's plane.
          for (final v in p.outline) {
            expect((v - p.centre).dot(p.normal), closeTo(0, 1e-9));
          }
        }
        for (final s in g.stickers) {
          expect(s.colorSlot, inInclusiveRange(0, g.colorSlotCount - 1));
        }
      });
    }

    test('sticker counts per puzzle', () {
      int count(PuzzleKind k) => PuzzleGeometry.of(k).stickers.length;
      expect(count(const Pyraminx(3)), 4 * 9);
      expect(count(const Pyraminx(4)), 4 * 16);
      expect(count(const Minx(MinxVariant.mega)), 12 * 11);
      expect(count(const Minx(MinxVariant.kilo)), 12 * 5);
      expect(count(const Skewb()), 6 * 5);
    });
  });

  group('Quat', () {
    test('yawPitch matches the design camera (front left, right side right)', () {
      final q = Quat.yawPitch(-0.62, 0.5);
      expect(q.rotate(const Vec3d(0, 0, 1)).x, lessThan(0));
      expect(q.rotate(const Vec3d(1, 0, 0)).z, greaterThan(0));
      expect(q.rotate(const Vec3d(0, 1, 0)).z, greaterThan(0));
    });

    test('composition applies the right-hand quaternion first', () {
      final a = Quat.axisAngle(const Vec3d(0, 1, 0), 0.7);
      final b = Quat.axisAngle(const Vec3d(1, 0, 0), -0.3);
      const v = Vec3d(0.2, -0.5, 0.9);
      final composed = (a * b).rotate(v);
      final stepwise = a.rotate(b.rotate(v));
      expect((composed - stepwise).length, lessThan(1e-12));
    });

    test('slerp ends at both endpoints', () {
      const a = Quat.identity;
      final b = Quat.axisAngle(const Vec3d(0, 0, 1), 1.2);
      const v = Vec3d(1, 0, 0);
      expect((a.slerp(b, 0).rotate(v) - v).length, lessThan(1e-9));
      expect((a.slerp(b, 1).rotate(v) - b.rotate(v)).length, lessThan(1e-9));
    });
  });

  test('movingFacelets of R on 3×3 are the 21 facelets of the R layer', () {
    final moving = Move.parse('R').movingFacelets(3);
    expect(moving.length, 9 + 4 * 3);
    final perm = Move.parse('R').permutation(3);
    for (var i = 0; i < perm.length; i++) {
      if (perm[i] != i) expect(moving, contains(i));
    }
  });
}
