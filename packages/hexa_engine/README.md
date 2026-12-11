# hexa_engine

Layer 1 (Entities) of HexaBlock Suite: the hex geometry and the single generic game engine that the four variants share.

## Rules

- **Pure Dart.** `pubspec.yaml` declares no Flutter and no outer layer, so importing them does not compile. It depends only on `hexa_common` and on `meta`, which adds annotations for the analyzer and no runtime code.
- **The engine does not know the variants.** They live in the `hexa_variants` package, which depends on this one and never the other way round (ADR-0002, with layer 1 split into two packages).
- **No nullable types in public signatures.** Absence is `Optional<T>`, and an operation that can fail returns `Result<T, E>`; both come from `hexa_common`.
- **Failures are part of the type.** Anything the player can ask for answers a `Result` (a rejected move, undo with nothing to undo, pausing a finished game), and normal absence is an `Optional` (an exhausted piece source, the end of a board traversal). These methods are marked `@useResult`, so ignoring the answer is an analyzer warning; implementations should repeat the annotation, because the analyzer checks the member that is actually called. Exceptions are kept only for programming errors: an invalid argument (a negative radius, an undo limit below one, redo without undo, restoring a game that is already over, asking for a random number below one), or writing a cell outside the board (the rules validate a move before they apply it).

## Bounded generics

| Type | Constraint | Why |
| --- | --- | --- |
| `IHexIterator<T>` | `T extends Object` | `next` returns `Optional<T>`, so the end of the walk is `Optional.empty()` and never an element holding null. |
| `HexBoard<TCell>` | `TCell extends Object` | `cellAt` returns `Optional<TCell>`, so an empty cell is `Optional.empty()` and never a cell holding null. |
| `IGameState<TCell>` | `TCell extends Object` | A state holds a `HexBoard<TCell>`, so it inherits the board's bound. |
| `IGameRules<TCell, TMove, TState>` and `GameRulesTemplate<…>` | `TState extends IGameState<TCell>` (and `TCell extends Object`) | The engine can ask any state for its board without knowing which variant it is; without the bound it would need an `if` per variant. |
| `IPieceSource<TPiece>` | `TPiece extends Object` | `next` answers `Optional<TPiece>`, so an exhausted source is `Optional.empty()` and never a piece that is null. |
| `GameEngine<TCell, TMove, TState>` and `GameSession<…>` | `TState extends IGameState<TCell>` (and `TCell extends Object`) | They hold the rules, so they make the same promise: any state has a board. |
| `GameVariantFactory<TCell, TMove, TState, TPiece>` | the bounds above, plus `TPiece extends Object` | It builds the rules and the piece source, so it repeats their bounds. |
| `IMergeable<T>` | `T extends IMergeable<T>` | Merging two cells of a type gives a cell of that same type (two `NumberTile`s give a `NumberTile`), so the cell type is never lost. |
| `MergeSlider<TCell>` | `TCell extends IMergeable<TCell>` | The slider asks two cells whether they merge and merges them, without knowing which variant's cell it is (the bound of §3.1's example). |

## Folders

Each folder under `lib/src/` matches a group of the class diagram: `geometry` and `board` (board geometry and traversals), `contracts` (what each variant implements or extends), `capabilities` (optional capabilities, progress, randomness and listeners), `session` (the engine, the game session and its phases), `reusable` (implementations that several variants share), `turn` (turn results and values), `events` and `shared` (shared concepts).

The bounds of `Optional` and `Result` are explained in `hexa_common`.

## The turn template

`GameRulesTemplate.playTurn` fixes the order of a turn: validate → apply → resolve → evaluate (Template Method). The four steps are `@protected`, the `#` of the class diagram: Dart has no protected visibility, so the analyzer enforces it, and calling a step from outside the rules class hierarchy is a warning that fails CI.

`IGameRules.check(state, move)` asks whether a move is allowed without playing it. `GameRulesTemplate` implements it as `validate`, the first step, so the rule is written once; `GameEngine.check` and `GameSession.check` pass it on (the session first asks its phase whether a move is allowed at all). It sends no events and uses no random numbers, which is why `validate` only looks and never changes anything. Layer 2 offers it as the `CheckMoves` query.

The analyzer checks the annotation on the member that is actually called. A variant's rules must therefore repeat `@protected` on each step it overrides; otherwise its steps can be called through the concrete type (`MergeRules`).

## Engine and game session

- **`GameEngine` plays one turn and keeps no game.** It receives the current `GameSnapshot`, lets the rules play the turn, asks the scoring policy for the points and notifies its listeners (Observer), adding `GameOver` when the game ends or `MoveWasRejected` when the rules reject a move.
- **`GameSession` is one game over time.** It keeps the current snapshot and asks its phase (State: playing, paused or finished) whether a move, a pause or a resume is allowed. Paused time never counts. When the game ends it keeps the `GameResult`, with its points, and stars if the variant awards them.
- **Undo, redo and the stopwatch are optional.** The session offers them as `Optional<IUndoable>`, `Optional<IRedoable>` and `Optional<ITimed>`, following the variant's `VariantCapabilities`, so a variant without undo has no undo object at all. Undo and redo go back and forth between snapshots kept by `MoveHistory` (Memento); `UndoPolicy` says how many moves back and how many times per game (Hexa Merge: one move, once per game). Undoing and redoing count as moves, so they are not free for a variant that scores them, and the undos used travel with the snapshot, so "continue game" does not give them back.
- **Every variant gives points; stars come from them.** The factory's `IScoringPolicy` scores each turn: it receives the turn's events (ending with `GameOver` when the game ends) and the `PlayStats`, so a variant can score the whole game in its last turn. The factory may also have an `IStarRating`, which turns the final points into stars. The best scores of the progress (`LevelProgress.best`, `PlayerProgress.bestScore`) stay an `Optional<Score>`: before the first game there is none, which is not zero.
- **`GameVariantFactory` builds one variant's family** (Abstract Factory) and puts it together in a fixed order. Every session gets fresh rules, piece source and randomness, so no two games share hidden state.
- **Randomness is the project's own generator** (`SeededRandomSource`, xorshift32): the same seed gives the same numbers on the phone, on the web and with any Dart version. It only uses bit operations, which give the same 32-bit results in Dart and in JavaScript.
- **"Continue game" keeps the same random numbers.** The generator's whole state is one number, which `GameSession.seedToContinue()` gives; a session restored with it gets the numbers the first one would have got next, so closing and opening the app does not change the next piece. `GameSession.levelId()` says which level to build again.
- The phases, the history and the random generator are not exported: other packages only see the session and the factory.

## Reusable implementations

Classes that several variants share, so no variant writes them again:

- **Piece sources** (Strategy): `RandomPieceSource` draws forever from a list of candidates; a candidate listed several times comes out more often. `FixedPieceSource` gives a level's pieces in order, once each.
- **`MergeSlider`** slides every cell towards one of the six directions and merges equal neighbours; a cell merges at most once per slide, the pair closest to the edge first. It walks the board by its lines (Iterator). It also records where each cell went (`SlideOutcome.moves`, a list of `CellSlide` from one cell to another), so a variant can report the movement as an event; the engine reports facts and never animations. Hexa Merge uses it, and any variant whose cells can merge could.
- **`RandomEmptyCellPicker`** picks one of a board's empty cells at random, always walking the cells in the same order, so the same seed picks the same cell. Hexa Merge uses it for its new tiles, and any variant that adds pieces by itself could.
- **`BonusMultiplierScoring`** (Decorator) multiplies the points of any scoring policy without touching it: the "different scoring policy" variation of §3.1. In a variant with stars it also gives more stars, because they come from the points: a bonus is worth both.
- **`ScoreStarRating`** (Strategy) gives one star for each limit of points the score reaches. Hexa Fit uses it, and any variant with points could.
- **Progress models** (Strategy): `HighScoreProgressModel` keeps the best score (endless variants; a defeat still counts). `LevelsProgressModel` records completed levels, keeping the best score and stars of each, and opens a level when the one before it is completed; it is the only one that implements `ILevelUnlockPolicy` (ISP).

## Walking the board

`HexBoard` hands out `IHexIterator` objects (Iterator pattern) for every cell, its lines along an axis, the neighbours of a cell and the ring around a centre. The concrete iterators depend on how the board is built, so they are not exported: code that walks the board only knows the interface.

`next()` takes the next element and answers an `Optional`: empty when the walk is over, instead of throwing. `hasNext()` asks the same without taking an element.

## Commands

Run them from this folder:

```bash
dart pub get
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
```

Tests: `dart test` (see `test/`; the fake game is in `test/support/fake_variant.dart`).
