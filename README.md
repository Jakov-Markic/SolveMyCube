# SolveMyCube

SolveMyCube is a Flutter app that helps you solve a Rubik's cube. You show
the cube to the camera (or paint the colours in by hand), the app checks
that the cube is possible, finds a solution and then plays it back move by
move on a 3D cube, so you can follow along with your real cube.

It is my student project, so the code is split into small parts that each
do one job.

## What the app can do

- **Scan** the cube with the camera. A small AI model (TFLite) finds the
  cube's corners and the app reads the sticker colours.
- **Manual input**: paint the stickers yourself, in 3D or on a flat 2D face.
- **Check** the cube: wrong colour counts, impossible pieces, twisted
  corners, flipped edges and parity are all caught before solving.
- **Solve** it with the CFOP method (cross, F2L, OLL, PLL).
- **Show the solution** on a 3D cube: play, pause, step back/forward,
  change speed, see which stage you are in.
- **Timer** for speedcubing, with a scramble, best time and average of 5.
- **Settings**: light/dark theme, solver choice and more.
- 3D previews of other puzzles too (2x2 up to 11x11, Pyraminx, Megaminx,
  Skewb). Scanning and solving only work for the 3x3 for now.

## How to run it

```
flutter pub get
flutter run
```

Checks I run before every change:

```
dart format .
flutter analyze
flutter test
```

The cube logic package has its own tests: `cd packages/cube_core` and
`dart test`.

## Folder structure

```
solve_my_cube/
├── lib/
│   ├── main.dart             start of the app
│   ├── app/                  the "frame" of the app
│   │   ├── app.dart          main screen with the Home / Timer / Settings tabs
│   │   ├── app_scope.dart    shares settings, cameras and the solver with all screens
│   │   ├── routes.dart       how you go from one screen to another
│   │   ├── theme/            colours, spacing, fonts, cube colours (light and dark)
│   │   └── widgets/          buttons, chips, tabs and other shared UI pieces
│   ├── core/                 small helpers used everywhere
│   │   ├── cube_face.dart    the 6 faces and their colours
│   │   ├── color_utils.dart  comparing colours
│   │   ├── cube_state_adapter.dart  converts colours <-> cube_core state
│   │   ├── app_error.dart    errors with a message the user can read
│   │   └── log.dart          debug logging
│   ├── algorithms/           the solvers
│   │   ├── rubik_cube.dart   3x3 cube model used by the solvers (moves, rotations)
│   │   ├── cfop/             CFOP solver: cross, F2L, OLL, PLL
│   │   ├── kociemba/         two-phase solver (work in progress)
│   │   └── thistlethwaite/   four-phase solver (work in progress)
│   └── features/             one folder per part of the app
│       ├── home/             home screen
│       ├── picker/           choose a puzzle
│       ├── preview/          look at the puzzle and pick scan or manual input
│       ├── scan/             camera, AI detection, colour reading, review
│       ├── manual_input/     paint the cube by hand (3D and 2D)
│       ├── solve/            solving in the background and the solution player
│       ├── visualize/        my own 3D renderer (draws the cube on a Canvas)
│       ├── timer/            speedcubing timer
│       └── settings/         settings screen and saving settings
├── packages/
│   └── cube_core/            pure Dart cube logic, no Flutter inside
│       └── lib/src/
│           ├── model/        CubeState (any NxN), faces, sticker positions
│           ├── moves/        move parsing (R, U', M2, x ...) and simplifying
│           ├── validation/   checks if a cube can really exist
│           ├── solvers/      the Solver interface every solver follows
│           ├── puzzles/      list of supported puzzles
│           ├── geometry/     3D shapes of every puzzle
│           └── notation/     move descriptions and scrambles
├── assets/models/            the TFLite model for scanning
└── test/                     tests, same folders as lib/
```

Most feature folders are split the same way:

- `data/` talks to the outside world (camera, AI model, saved settings).
- `application/` holds the logic and the state of a screen (controllers).
- `presentation/` is only the screens and widgets.

So a screen never does the solving or reads files itself, it asks its
controller, and the controller asks a service.

## How a solve works

1. Scan or paint the cube. All stickers go into one `ScanSession`.
2. `SolveService` checks the cube with `CubeValidator`.
3. The solver runs in a separate isolate (background thread) with a time
   limit, so the app never freezes.
4. The moves are replayed on a fresh cube to make sure they really solve it.
5. The solution page plays the moves on the 3D cube.

## Training the AI model

The scanning model is trained in a separate project, `rubik_training`
(Python, YOLO pose with 8 cube corners), and exported to TFLite.
