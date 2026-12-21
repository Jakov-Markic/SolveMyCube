# cube_core

Pure-Dart cube logic for SolveMyCube. **Never import Flutter here**: colours
belong to the app, and this package works with `Face` labels only.

| Piece | File |
|---|---|
| `Face` (app order `F R U B L D`) | `lib/src/model/face.dart` |
| `CubeState` (immutable, any N×N) | `lib/src/model/cube_state.dart` |
| Facelet geometry (shared by moves and validation) | `lib/src/model/geometry.dart` |
| `Move`, `parseAlgorithm` (faces, wide, `M E S`, `x y z`) | `lib/src/moves/move.dart` |
| `simplifyAlgorithm` | `lib/src/moves/simplify.dart` |
| `CubeValidator` (3×3) | `lib/src/validation/cube_validator.dart` |
| `Solver`, `SolveResult`, `SolveStage` | `lib/src/solvers/solver.dart` |

## Sticker orientation and the facelet string

`CubeState` stores facelets in app order `[F, R, U, B, L, D][row][col]`,
row 0 / col 0 at the top-left of the face as seen from outside, holding the
cube so that:

| Face | On top of the image | Col 0 is next to |
|---|---|---|
| F, R, B, L | U | the face to its left (F→L, R→F, B→R, L→B) |
| U | B | L |
| D | F | L |

This is exactly the orientation of the standard `URFDLB` facelet string used
by Kociemba-style solvers, so `toFaceletString()` / `fromFaceletString()`
only reorder whole faces (`U R F D L B`) and never rotate stickers. A solved
3×3 is `UUUUUUUUURRRRRRRRRFFFFFFFFFDDDDDDDDDLLLLLLLLLBBBBBBBBB`.

## Commands

```bash
dart pub get
dart analyze
dart test
```
