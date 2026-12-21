/// Pure-Dart Rubik's cube core for SolveMyCube: model, moves, notation,
/// validation, the solver interface, the puzzle catalogue and 3D render
/// geometry. Must never import Flutter.
library;

export 'src/geometry/cube_mesh.dart' show faceNormal, kFaceAxes, stickerGap;
export 'src/geometry/puzzle_geometry.dart';
export 'src/geometry/vec3d.dart';
export 'src/model/cube_state.dart';
export 'src/model/face.dart';
export 'src/model/geometry.dart' show CubeGeometry, Vec3;
export 'src/moves/move.dart';
export 'src/moves/simplify.dart';
export 'src/notation/move_description.dart';
export 'src/notation/scramble.dart';
export 'src/puzzles/puzzle_catalog.dart';
export 'src/puzzles/puzzle_kind.dart';
export 'src/solvers/solver.dart';
export 'src/validation/cube_validator.dart';
