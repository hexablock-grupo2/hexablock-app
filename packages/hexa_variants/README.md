# hexa_variants

Layer 1 (Entities) of HexaBlock Suite: the four game variants. Each one is an **instance** of the single generic engine in `hexa_engine`, not a copy of it.

## Rules

- **Pure Dart.** It depends only on `hexa_engine`, `hexa_common` and `meta`; importing Flutter or an outer layer does not compile.
- **The engine does not know the variants.** This package depends on `hexa_engine`, never the other way round (ADR-0002, with layer 1 split into two packages).
- **One folder per variant** under `lib/src/`. A fifth variant adds a folder and edits none of the others.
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

## Commands

Run them from this folder:

```bash
dart pub get
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
```

The package has no tests yet. CI runs `dart test` as soon as a `test/` folder exists.
