# hexa_variants

Layer 1 (Entities) of HexaBlock Suite: the four game variants. Each one is an **instance** of the single generic engine in `hexa_engine`, not a copy of it.

## Rules

- **Pure Dart.** It depends only on `hexa_engine`, `hexa_common` and `meta`; importing Flutter or an outer layer does not compile.
- **The engine does not know the variants.** This package depends on `hexa_engine`, never the other way round (ADR-0002, with layer 1 split into two packages).
- **One folder per variant** under `lib/src/`. A fifth variant adds a folder and edits none of the others. `lib/src/shared/` holds what more than one variant uses: `TileColor`, the project's own colours (Hexa Lines and Hexa Sort); and `InvalidLevel`, why a level file is not valid (Hexa Sort and Hexa Fit).
- **The rules walk the board with its iterators** (`cells()`, `linesAlong`, `neighborsOf`), stopping as soon as they know the answer, and never see how the board stores its cells.
- **A variant fills the engine's type parameters with its own classes** and writes only what is its own: cell, move, state, rules (extending `GameRulesTemplate`), scoring, events and factory (extending `GameVariantFactory`). Everything else (board, turn order, session, undo, progress, piece sources) comes from the engine.
- **The rules repeat `@protected` on each step they override,** and the factories on each `create…` step (see the `hexa_engine` README).

## Hexa Merge (`lib/src/hexa_merge/`)

| Engine type parameter | Hexa Merge class |
| --- | --- |
| `TCell` | `NumberTile`: a power of two. Not `int`, because `int` cannot implement `IMergeable<NumberTile>` |
| `TMove` | `Slide`: one of the six directions |
| `TState` | `MergeState`: only the board |
| `TPiece` | `NumberTile`: the new tile after each slide |

- **Rules** (`MergeRules`):
  - a slide is allowed only if it changes the board;
  - every tile slides to the edge, and equal tiles merge (`MergeSlider` from the engine); the first event of a slide is `TilesSlid`, with where each tile was and where it ended (also the ones that stayed);
  - then a new tile appears on a random empty cell;
  - the game is lost when no slide changes the board. It is endless: there is no victory.
- **New tiles** as in 2048: a 4 one time in ten, otherwise a 2.
- **Scoring** (`MergeScoring`): the sum of the values produced by the merges.
- **Undo:** the last move, once per game. No redo and no stopwatch. Undo does not rewind the random generator, by team decision, so after an undo the next new tile can be different.
- **Factory** (`HexaMergeFactory`): a hexagon of radius 2 by default. The radius and the scoring policy are configuration, so another board size or another scoring needs no new class.

## Hexa Lines (`lib/src/hexa_lines/`)

| Engine type parameter | Hexa Lines class |
| --- | --- |
| `TCell` | `TileColor`: the colour of a filled cell |
| `TMove` | `PlacePiece`: a tray position and the anchor cell |
| `TState` | `LinesState`: the board, the tray and the streak |
| `TPiece` | `ColoredPiece`: a shape and its colour |

- **Rules** (`LinesRules`):
  - a piece must be in the tray and fit completely on free cells, with no gravity;
  - every full line on the three axes is removed, all at once, so a cell shared by two lines counts once;
  - `PiecePlaced` carries the cells the piece filled and its colour, because the board after the turn does not show them when the piece completed a line;
  - when the three pieces are used, a new tray comes;
  - the game is lost when no tray piece fits anywhere. It is endless: there is no victory.
- **Scoring** (`LinesScoring`, team formula R6): placed cells + cleared cells × 10 × multiplier. The multiplier is the lines of the turn (combo) plus a streak bonus: one for each previous turn in a row that also cleared a line, at most 4. The cap is on the streak bonus only, so the multiplier can go above 4 (see [`docs/SCORING.md`](../../docs/SCORING.md)).
- **Pieces:** the standard catalog has poly-hexagons of 1 to 5 cells: a single cell, lines of 2 to 5 along each axis, two triangles and a rhombus, in every colour and all equally likely. Another piece shape is another catalog given to the factory; no rule changes.
- **No undo,** no redo and no stopwatch.
- **Factory** (`HexaLinesFactory`): a hexagon of radius 4 by default. The radius, the catalog and the scoring policy are configuration.

## Hexa Sort (`lib/src/hexa_sort/`)

| Engine type parameter | Hexa Sort class |
| --- | --- |
| `TCell` | `ColorStack`: a stack of coloured chips |
| `TMove` | `PlaceStack`: the empty cell where the offered stack goes |
| `TState` | `SortState`: the board, the offered stack and the goals |
| `TPiece` | `ColorStack`: the tray offers stacks |

- **Rules** (`SortRules`):
  - the offered stack goes only on an empty cell, and placing it raises a `stack-placed` event first (it scores nothing, and only gives the move a sound);
  - then the cascade: while two neighbouring stacks show the same colour on top, the top chips of one move onto the other. Each step goes towards the stack with the most chips of that colour on top; on a tie, towards the cell that comes first by (q, r) (R4);
  - a stack that gathers ten chips of one colour on top loses those ten and meets one goal (R3);
  - the level is won when its goals are met and lost when the board is full.
- **Scoring** (`SortScoring`): 1 point for every chip that moves, plus 50 for every completed stack.
- **Stacks offered** (`SortStackSource`): 2 to 4 chips, one colour on top and sometimes a second one under it, in the level's colours. It never runs out.
- **Levels** (`SortLevel`, built only by `SortLevelBuilder`): board radius, goals and colours. The builder checks the data once and answers `Result<SortLevel, InvalidLevel>`. The level files themselves are read in layer 3.
- **No undo,** no redo and no stopwatch. Progress counts completed levels, without stars (§1.5).

## Hexa Fit (`lib/src/hexa_fit/`)

| Engine type parameter | Hexa Fit class |
| --- | --- |
| `TCell` | `PieceId`: which piece covers the cell, so the whole piece can be taken off again |
| `TMove` | `FitMove`: `PlaceFitPiece`, `RemoveFitPiece` or `RotateFitPiece` |
| `TState` | `FitState`: the figure and the level's pieces, each turned as it is now |
| `TPiece` | `FitPiece`: an id and a shape |

- **Rules** (`FitRules`):
  - a piece is placed only where it fits completely inside the figure, on free cells, and only if it is not already placed;
  - a placed piece can be taken off again; it goes back to the tray turned as it was;
  - a piece is turned one step of 60 degrees, either way, only while it is off the figure, and the turn raises a `FitPieceTurned` event;
  - the level is won when the figure is completely covered. There is no defeat.
- **Turning is a move** (§1.5 lists "rotar pieza" among the moves of Hexa Fit). The turned piece is kept in the state as a piece like any other: `FitPiece.rotated(direction)` answers the same piece with its shape turned.
- **The board is the only record of what is placed:** `FitState.isPlaced` asks the board instead of keeping a second list.
- **Scoring** (`FitScoring`, team formula R5), all at once when the figure is covered: 1000 points for finishing, and for each goal reached (the level's moves and its time, `StarThresholds`) 500 more plus up to 400 for what was left of it. Placing, taking off, turning, undoing and redoing are moves; paused time does not count. The formula and an example are in [`docs/SCORING.md`](../../docs/SCORING.md).
- **Stars** (`ScoreStarRating`, from the engine): they come from the points, at 1000, 1500 and 2000 (`FitScoring.starLimits`). The extra points never add up to a whole goal, so it is always one star for finishing and one for each goal.
- **Levels** (`FitLevel`, built only by `FitLevelBuilder`): the figure, the pieces and the star limits. The builder checks that the pieces add up to the figure's size (§1.2). The level readers of `hexa_adapters` build a level only through it.
- **Undo without limit, redo and a stopwatch.** The pieces come from a `FixedPieceSource`: no randomness.

## Commands

Run them from this folder:

```bash
dart pub get
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart test
```

Tests are in `test/`; CI runs `dart test` with a coverage gate.
