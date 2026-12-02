# hexa_engine

Layer 1 (Entities) of HexaBlock Suite: the hex geometry and the single generic game engine that the four variants share.

## Rules

- **Pure Dart.** `pubspec.yaml` declares no Flutter and no outer layer, so importing them does not compile. It depends only on `hexa_common` and on `meta`, which adds annotations for the analyzer and no runtime code.
- **The engine does not know the variants.** They live in the `hexa_variants` package, which depends on this one and never the other way round (ADR-0002, with layer 1 split into two packages).
- **No nullable types in public signatures.** Absence is `Optional<T>`, and an operation that can fail returns `Result<T, E>`; both come from `hexa_common`.
- **Failures are part of the type.** Anything the player can ask for answers a `Result` (a rejected move, undo with nothing to undo, pausing a finished game), and normal absence is an `Optional` (an exhausted piece source, the end of a board traversal). These methods are marked `@useResult`, so ignoring the answer is an analyzer warning; implementations should repeat the annotation, because the analyzer checks the member that is actually called. Exceptions are kept only for programming errors: an invalid constructor argument, or writing a cell outside the board (the rules validate a move before they apply it).

## Bounded generics

| Type | Constraint | Why |
| --- | --- | --- |
| `IHexIterator<T>` | `T extends Object` | `next` returns `Optional<T>`, so the end of the walk is `Optional.empty()` and never an element holding null. |
| `HexBoard<TCell>` | `TCell extends Object` | `cellAt` returns `Optional<TCell>`, so an empty cell is `Optional.empty()` and never a cell holding null. |
| `IGameState<TCell>` | `TCell extends Object` | A state holds a `HexBoard<TCell>`, so it inherits the board's bound. |
| `IGameRules<TCell, TMove, TState>` and `GameRulesTemplate<…>` | `TState extends IGameState<TCell>` (and `TCell extends Object`) | The engine can ask any state for its board without knowing which variant it is; without the bound it would need an `if` per variant. |
| `IPieceSource<TPiece>` | `TPiece extends Object` | `next` answers `Optional<TPiece>`, so an exhausted source is `Optional.empty()` and never a piece that is null. |
| `IMergeable<T>` | `T extends IMergeable<T>` | Merging two cells of a type gives a cell of that same type (two `NumberTile`s give a `NumberTile`), so the cell type is never lost. |

## Folders

Each folder under `lib/src/` matches a group of the class diagram: `geometry` and `board` (board geometry and traversals), `contracts` (what each variant implements or extends), `capabilities` (optional capabilities, progress, randomness and listeners), `session` (the game session), `turn` (turn results and values), `events` and `shared` (shared concepts).

The bounds of `Optional` and `Result` are explained in `hexa_common`.

## The turn template

`GameRulesTemplate.playTurn` fixes the order of a turn: validate → apply → resolve → evaluate (Template Method). The four steps are `@protected`, the `#` of the class diagram: Dart has no protected visibility, so the analyzer enforces it, and calling a step from outside the rules class hierarchy is a warning that fails CI.

The analyzer checks the annotation on the member that is actually called. A variant's rules must therefore repeat `@protected` on each step it overrides; otherwise its steps can be called through the concrete type (`MergeRules`).

## Walking the board

`HexBoard` hands out `IHexIterator` objects (Iterator pattern) for its lines along an axis, the neighbours of a cell and the ring around a centre. The concrete iterators depend on how the board is built, so they are not exported: code that walks the board only knows the interface.

`next()` takes the next element and answers an `Optional`: empty when the walk is over, instead of throwing. `hasNext()` asks the same without taking an element.

## Commands

Run them from this folder:

```bash
dart pub get
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
```

The package has no tests yet. CI runs `dart test` as soon as a `test/` folder exists.
