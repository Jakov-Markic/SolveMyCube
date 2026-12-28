# 3×3 solvers

| Id | Settings label | Stages | Moves (1,000 scrambles) | Time per solve* | Tables in memory |
|---|---|---|---|---|---|
| `cfop` | CFOP | Cross, F2L ×4, OLL, PLL | 53.8 avg, 66 max | median 110 ms | 0.3 MB |
| `zz` | ZZ | EOLine, Left block, Right block, OLL, PLL | 48.9 avg, 60 max | under 1 ms | 3.1 MB |
| `beginner` | Beginner | Cross, F2L, OLL, PLL (layer by layer) | long | fast | none |
| `kociemba` | Shortest · Kociemba | Phase 1, Phase 2 | 20.1 avg, 22 max | median 74 ms, max 500 ms | 5.5 MB |
| `thistlethwaite` | Thistlethwaite | 4 phases | 31.0 avg, 38 max | under 1 ms | 6.1 MB |

\* Compiled Dart on a desktop x86 CPU, after the tables are built. A phone is roughly
2–4× slower. Measured with `tool/solver_tables.dart --solves 1000` on 2026-12-28.

## Layout

- `search/`: the shared engine. `CubieCube` (the cube as pieces), coordinates,
  table builders (`tables.dart`), `PieceSearch` (IDA* for "solve these pieces"),
  `stagedResult` (joins stages and merges turns at stage boundaries).
- `kociemba/`, `thistlethwaite/`: table-driven computer solvers.
- `methods/`: human methods (CFOP, ZZ) and the OLL/PLL algorithm sets.
- `cfop/`: the original layer-by-layer solver, now `BeginnerSolver`.

Everything except `cfop/` and `rubik_cube.dart` is pure Dart: no Flutter imports, so
it runs in the solver isolate, in `flutter test` and in `dart run tool/...`.

## The tables ("database")

Kociemba, Thistlethwaite, CFOP and ZZ look moves up in tables instead of trying
everything. Two kinds:

- **Move tables**: for a number describing part of the cube (for example how the 8
  corners are twisted, 0–2186), where that number goes after each of the 18 turns.
- **Distance tables**: for each such number (or pair of numbers), how many turns it
  is from solved. The search only follows turns that can still finish in time, which
  cuts billions of positions down to thousands.

**How they are created.** By code, on the phone, the first time a solver is used:
breadth-first search from the solved cube, marking each position with its distance.
Nothing is downloaded and nothing is shipped in the app, so the APK does not grow.
The app builds the chosen solver's tables in the background at start-up
(`SolveService.warmUp`) in one long-lived solver isolate, so later solves reuse them.

**How big.** About 1–1.4 s and 5–6 MB of memory for Kociemba or Thistlethwaite on a
desktop CPU, less for CFOP and ZZ; 15 MB if all four are built. If phone build times
turn out too slow, the same tables can be shipped as assets: packed at 4 bits per entry
the distance tables are 6.3 MB, 2.0 MB gzipped (`--out` writes them), still far under the 100 MB limit.

**How they are tested.**
- `dart run tool/solver_tables.dart` builds every table, checks each distance table
  (goal at 0, sane maximum), prints build time, size and a checksum, then solves
  seeded scrambles with every solver and replays each answer.
- `test/algorithms/search_solvers_test.dart`: turns match the app's move engine, every
  one of the 216 OLL and 288 PLL cases is covered by one algorithm, and 100 seeded
  scrambles per solver are replayed and solved.
- `SolveService` replays every answer before showing it, as before.
