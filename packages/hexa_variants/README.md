# hexa_variants

Layer 1 (Entities) of HexaBlock Suite: the four game variants. Each one is an **instance** of the single generic engine in `hexa_engine`, not a copy of it.

## Rules

- **Pure Dart.** It depends only on `hexa_engine`, `hexa_common` and `meta`; importing Flutter or an outer layer does not compile.
- **The engine does not know the variants.** This package depends on `hexa_engine`, never the other way round (ADR-0002, with layer 1 split into two packages).
- **One folder per variant** under `lib/src/`. A fifth variant adds a folder and edits none of the others. `lib/src/shared/` holds what more than one variant uses: `TileColor`, the project's own colours (Hexa Lines and Hexa Sort).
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
  - every tile slides to the edge, and equal tiles merge (`MergeSlider` from the engine);
  - then a new tile appears on a random empty cell;
  - the game is lost when no slide changes the board. It is endless: there is no victory.
- **New tiles** as in 2048: a 4 one time in ten, otherwise a 2.
- **Scoring** (`MergeScoring`): the sum of the values produced by the merges.
- **Undo:** the last move, once per game. No redo and no stopwatch.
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
  - when the three pieces are used, a new tray comes;
  - the game is lost when no tray piece fits anywhere. It is endless: there is no victory.
- **Scoring** (`LinesScoring`, team formula R6): placed cells + cleared cells × 10 × multiplier. The multiplier is the lines of the turn (combo) plus one for each previous turn in a row that also cleared a line (streak), up to 4.
- **Pieces:** the standard catalog has poly-hexagons of 1 to 5 cells: a single cell, lines of 2 to 5 along each axis, two triangles and a rhombus, in every colour and all equally likely. Another piece shape is another catalog given to the factory; no rule changes.
- **No undo,** no redo and no stopwatch.
- **Factory** (`HexaLinesFactory`): a hexagon of radius 4 by default. The radius, the catalog and the scoring policy are configuration.

## Commands

Run them from this folder:

```bash
dart pub get
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
```

The package has no tests yet. CI runs `dart test` as soon as a `test/` folder exists.
