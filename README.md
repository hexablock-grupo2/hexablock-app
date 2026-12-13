# HexaBlock Suite — Game Client

[![commitlint](https://github.com/hexablock-grupo2/hexablock-app/actions/workflows/commitlint.yml/badge.svg?event=pull_request)](https://github.com/hexablock-grupo2/hexablock-app/actions/workflows/commitlint.yml)
[![flutter-app](https://github.com/hexablock-grupo2/hexablock-app/actions/workflows/flutter-app.yml/badge.svg)](https://github.com/hexablock-grupo2/hexablock-app/actions/workflows/flutter-app.yml)
[![dart-packages](https://github.com/hexablock-grupo2/hexablock-app/actions/workflows/dart-packages.yml/badge.svg)](https://github.com/hexablock-grupo2/hexablock-app/actions/workflows/dart-packages.yml)
[![tests: 3,033 passing](https://img.shields.io/badge/tests-unit%20%7C%20integration%20%7C%20widget%20(3%2C033)-brightgreen.svg)](#running-tests)
[![license: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

> Four hexagonal puzzle games — Hexa Lines, Hexa Fit, Hexa Sort, Hexa Merge — built on **one generic engine**.

## Table of contents

- [Description](#description)
- [Demo / Screenshots](#demo--screenshots)
- [Architecture](#architecture)
- [Generic Engine](#generic-engine)
- [Design Patterns](#design-patterns)
- [SOLID Principles](#solid-principles)
- [AOP](#aop)
- [Getting Started](#getting-started)
- [Running Tests](#running-tests)
- [AI Usage Documentation](#ai-usage-documentation)
- [Contributing](#contributing)
- [License](#license)

## Description

HexaBlock Suite is a mobile app with four puzzle games on hexagonal boards. It is the game client of a university project; the REST API is in a separate repository (`hexablock-api`).

| Game | What you do | Levels | Undo |
| --- | --- | --- | --- |
| Hexa Lines | Place pieces and complete lines on 3 axes | No (endless, best score) | No |
| Hexa Fit | Fit every piece into a closed shape | 15 | Unlimited undo and redo |
| Hexa Sort | Stack chips and merge stacks of the same colour | 10 | No |
| Hexa Merge | Slide in 6 directions and merge equal numbers | No (endless, best score) | One |

The point of the project is **one engine, not four games**: the board, the turn flow, undo, saving, sound, screens and use cases are written once. Each game only adds its own cell, move, state, rules, scoring and a small adapter.

Features: offline play with progress saved on the device; a welcome screen with direct **Start playing**, **Sign in**, **Register**, and **Settings** actions entering the variant hub with Continue / New game / Play; pieces that follow the finger and an outline of where they land (solid when they fit, dashed when they do not); a hint (a shaking piece, glowing cells or arrows) when the player has been stuck for a while; animated turns (pieces slide, chains and merges step by step, a win or lose moment at the end, and less motion when the phone asks for it); sound effects and music with separate mute switches and volume bars, and a choice of three music tracks; six themes (`Dark Mode` and `Light Mode` unlocked by default plus four variant-milestone rewards: `Paper`, `Neon`, `Candy`, `Pixel`) with clean faceted hexagons and an animated unlocking-padlock + confetti celebration when a theme unlocks; warning cards over any screen; Spanish and English; an optional account (log in, register and log out), progress sync and leaderboards when the app is built with an API address.

Technologies: Dart 3.14 and Flutter 3.50.2 (stable), `material_ui`, `audioplayers`, `shared_preferences`, `flutter_secure_storage`, `http`. The core is five pure Dart packages (no Flutter).

## Demo / Screenshots

## Demo

| Welcome | Home | Hexa Lines | Hexa Fit | Hexa Sort | Hexa Merge |
| :---: | :---: | :---: | :---: | :---: | :---: |
| ![Welcome](docs/screenshots/Welcome.png) | ![Home](docs/screenshots/Home.png) | ![HexaLines](docs/screenshots/HexaLines.png) | ![HexaFit](docs/screenshots/HexaFit.png) | ![HexaSort](docs/screenshots/HexaSort.png) | ![HexaMerge](docs/screenshots/HexaMerge.png) | 

> El resto de capturas se pueden encontrar en [`docs/screenshots/`](docs/screenshots/).
> 
> Capturas tomadas sobre el emulador de Android (`flutter run --dart-define=API_BASE_URL=https://hexablock-app.vercel.app`).

- **Android phone (main target):** release APKs are built and attached automatically on the [Releases page](https://github.com/hexablock-grupo2/hexablock-app/releases) whenever a `v*` tag is pushed (`v1.0.0`, `v1.1.0-rc.2`, and the final delivery tag). See [Install the APK](#install-the-apk-on-an-android-phone).
- **Web live preview:** hosted at [hexablock-app.vercel.app](https://hexablock-app.vercel.app) (deployed on every push to `main`, built with `API_BASE_URL=https://hexablock-api.vercel.app`; Android remains the main delivery target). CI checks the web build and `flutter run -d chrome` runs it locally.
- **Interactive architecture diagrams:** open [`docs/diagrams/viewer.html`](docs/diagrams/viewer.html) in any browser to explore the 3 diagrams and click any class to highlight its direct relations.

## Architecture

Clean Architecture with four layers. Dependencies point inwards only: an outer layer may import an inner one, never the reverse. Between packages, the `pubspec.yaml` files enforce it: layers 1 to 3 are separate pure Dart packages that do not list Flutter or any outer layer, so such an import does not compile ([ADR-0001](docs/adr/0001-use-flutter-with-pure-dart-packages.md), [ADR-0002](docs/adr/0002-map-clean-architecture-layers-to-packages-and-folders.md)). Inside the app (`lib/`) there is one package, so the compiler cannot help, and an architecture test checks the rule instead (see below).

| Layer | Where | What it holds |
| --- | --- | --- |
| 1. Entities | [`packages/hexa_engine`](packages/hexa_engine), [`packages/hexa_variants`](packages/hexa_variants) | The generic engine, and the four variants (each in its own folder). The variants depend on the engine, never the reverse |
| 2. Use cases | [`packages/hexa_application`](packages/hexa_application) | Generic use cases (`StartGame`, `ApplyMove`, `UndoMove`, …) and the **ports** (interfaces) they need |
| 3. Interface adapters | [`packages/hexa_adapters`](packages/hexa_adapters) | View models, mappers (including the turn animations), serializers, repositories, the HTTP client, level sources, the aspects (decorators) and one module per variant |
| 4. Frameworks and UI | [`lib/`](lib) | Screens, board painter and turn animator, themes, plugins (storage, sound, music, secure storage), translations and the composition root |
| Shared kernel | [`packages/hexa_common`](packages/hexa_common) | `Optional<T>` and `Result<T, E>`. Depends on nothing |

How the rule is checked:

- Each package may import only what its `pubspec.yaml` declares, and `depend_on_referenced_packages` is an analysis error.
- Architecture tests read the source files: [`hexa_engine`](packages/hexa_engine/test/architecture), [`hexa_variants`](packages/hexa_variants/test/architecture), [`hexa_application`](packages/hexa_application/test/architecture), [`hexa_adapters`](packages/hexa_adapters/test/architecture) and [the app](test/architecture/app_dependency_rule_test.dart). The last one allows only `lib/main.dart` and `lib/frameworks/di/` to import `hexa_variants` or to name a game id.
- Ports and adapters: layer 2 declares what it needs (`IGameSessionRepository`, `IClock`, `ILogger`, …). Layer 3 implements most of them. What needs Flutter or the device (preferences, secure storage, sound, asset bundle) is a layer 3 interface that layer 4 implements with the plugin.

![Clean Architecture layers](docs/diagrams/img/clean-architecture-layers.svg)

### Core Architecture Class Diagram

![Core Architecture Class Diagram](docs/diagrams/img/class-diagram.svg)

All three diagrams live in `docs/diagrams/` with editable sources in `docs/diagrams/src/`. Open [`docs/diagrams/viewer.html`](docs/diagrams/viewer.html) locally in any browser for the interactive 3-tab viewer (`Class Diagram`, `Layers`, `Extensibility`), where clicking any class highlights its direct dependencies (blue) and dependents (green) and opens an inspector with its attributes, methods, and clickable neighbors. The design decisions and their rationale are in [`docs/DESIGN_DECISIONS.md`](docs/DESIGN_DECISIONS.md).

### Composition root

`lib/main.dart` only starts the app. [`AppComposition`](lib/frameworks/di/app_composition.dart) builds every object by hand (no DI container) and is the only place that knows the concrete classes. The four games are registered in [`variants.dart`](lib/frameworks/di/variants.dart):

```dart
wiring.register(const HexaLinesModule());
wiring.register(const HexaFitModule());
wiring.register(const HexaSortModule());
wiring.register(const HexaMergeModule());
```

Without `API_BASE_URL`, `AppComposition` uses `OfflineServerGateways` (the app works offline); with it, `HttpServerGateways`.

### How a turn reaches the screen

The same path serves the four games, and nothing on it asks which game it is:

0. Before that, while the finger is still down: a tray piece that is picked up pops up (with a short sound and a light buzz) and follows the finger, above it so the finger does not cover it, at the size of the cells of the board. `PieceDrag` keeps it, and `Landing` looks in `GameScreenState.allowed` for the nearest cell where it fits, or else the cell under it. The piece is judged where its own cells are, not where the finger is. `OutlinePainter` outlines those cells: a **solid green line** when the game would accept the piece and a **dashed red line** when it would not, so colour is never the only difference. A swipe plays as soon as the finger has moved far enough.
1. The player drops a piece or swipes. `GameViewModel` turns the gesture into a move with the game's `IGestureToMoveMapper` and calls the `ApplyMove` use case, wrapped by the two aspects.
2. The engine plays the turn (`GameRulesTemplate.playTurn`) and returns the new state with its **events**: facts such as "a piece was placed" or "these tiles slid". The session is saved, and the audio listener plays the sound of any event that has a row in its table (today only the refused move).
3. The use case answers with an `ActiveGameResponse`: the new state and the `events`. The answers to undo, redo and pause carry no events, so they are not animated.
4. `GameViewModel` gives the game's `ITurnAnimationMapper` (a Strategy that the game's module supplies with `animations()`) the state on the screen, the events and the new state. It answers a `TurnAnimation`, which is plain data: how cells look and when, pieces that fly, effects and sound cues. It goes in `GameScreenState.animation`. The view model also asks the `CheckMoves` query which gestures the new state would accept; the answer is `GameScreenState.allowed`. The query runs `IGameRules.check`, which is only the first step of a turn (`validate`): it plays nothing and uses no random numbers.
5. In layer 4, `TurnAnimator` plays the animation over the board view: while it runs the painter draws the old board plus the steps, and at the end it draws the real board, so a mistake in an animation can never leave a wrong board. The cues play the sounds of the turn. A new move, undo, pause or leaving ends the animation at once, and the player can always act. If the phone asks for less motion, the cells jump to their place.

A move that the game refuses gets no warning card. The screen plays the `rejected` sound itself when the move check had already said no (the game is not asked, so the sound is heard once), the phone buzzes, a screen reader announces the reason, and the refusal is shown where it happened: a dropped piece shakes and goes back to the tray, a refused swipe nudges the pieces, and a refused tap shakes the selected piece.

A player who has done nothing for 5 seconds gets a hint. `IdleHintController` asks `GameViewModel.idleHint()`, which gives the `IdleHint` of the game's `IIdleHintMapper` (it reads the same move check answer, so it only suggests moves the game accepts). The tray item shakes, the turn buttons pulse, and `IdleHintPainter` lights cells or draws arrows for swipes. It shows for 2.6 seconds, comes back 8 seconds later, at most 3 times until the player moves, and any touch hides it.

The reasons are in [`docs/DESIGN_DECISIONS.md`](docs/DESIGN_DECISIONS.md) (D16, D17, A7, A8, F8 to F10, F14 to F17).

### Sounds and themes

- **Sound effects.** The 19 files in `assets/audio/sfx/` were made by the team with [`tool/generate_sounds.py`](tool/generate_sounds.py). A sound plays in one of two ways, never both for the same event: as a cue inside a turn animation, or as a row of the audio table for an event heard at once (`AudioEventListener`). The sound and music volume bars and the mute switches are saved in the settings. See [`assets/audio/README.md`](assets/audio/README.md).
- **Music.** Three tracks, chosen in the settings. They are CC0 works by other authors, listed in [`docs/THIRD_PARTY_NOTICES.md`](docs/THIRD_PARTY_NOTICES.md). `SeamlessMusic` overlaps the end of a track with its start, so the repeat has no gap. Known limit: after the first overlap the music holds no audio focus (see [`docs/KNOWN_ISSUES.md`](docs/KNOWN_ISSUES.md)).
- **Themes.** A theme is data: `HexaTheme` holds the colours, the cell finish (`showMarks` disabled by default for clean faceted cells), the board cues and the texture, and `hexaThemes` ([`hexa_themes.dart`](lib/frameworks/theme/hexa_themes.dart)) holds the six themes (`Dark Mode` and `Light Mode`, plus unlockable `Paper`, `Neon`, `Candy`, and `Pixel`). The painters read the theme and never ask which one is on. Milestones in [`variants.dart`](lib/frameworks/di/variants.dart) map each extra theme to one variant (levels completed or best score), evaluated via `GetAvailableThemesUseCase` and `CheckThemeUnlocksUseCase` and persisted through `LocalThemeUnlockRepository` over `IKeyValueStore`. Adding a theme is one entry in `hexaThemes`, its labels in the two ARB files, and an optional rule in `themeUnlockRules()` ([`docs/EXTENSIBILITY.md`](docs/EXTENSIBILITY.md)).

## Generic Engine

The engine is generic over the cell, the move and the state of a game. Each variant is an instance of it, not a copy. [`docs/EXTENSIBILITY.md`](docs/EXTENSIBILITY.md) shows, step by step, how a fifth game would be added.

![Extensibility diagram](docs/diagrams/img/extensibility-diagram.svg)

| Generic type | What it is | Where |
| --- | --- | --- |
| `HexBoard<TCell>` | Hexagonal board in axial coordinates `(q, r)`; immutable | [`hex_board.dart`](packages/hexa_engine/lib/src/board/hex_board.dart) |
| `IGameRules<TCell, TMove, TState>` | Valid moves, the turn, the end of the game | [`game_rules.dart`](packages/hexa_engine/lib/src/contracts/game_rules.dart) |
| `GameEngine<TCell, TMove, TState>` | Plays one turn of any variant and notifies listeners | [`game_engine.dart`](packages/hexa_engine/lib/src/session/game_engine.dart) |
| `IPieceSource<TPiece>` | Where pieces come from (seeded random, or a fixed list) | [`piece_source.dart`](packages/hexa_engine/lib/src/contracts/piece_source.dart) |
| `IScoringPolicy<TState>` | Points of a turn | [`scoring_policy.dart`](packages/hexa_engine/lib/src/contracts/scoring_policy.dart) |
| `IProgressModel` | What a finished game does to the progress (best score, or levels with stars) | [`progress_model.dart`](packages/hexa_engine/lib/src/capabilities/progress_model.dart) |
| `GameVariantFactory<TCell, TMove, TState, TPiece>` | Builds the family of one variant | [`game_variant_factory.dart`](packages/hexa_engine/lib/src/contracts/game_variant_factory.dart) |

How each variant fills the parameters:

| Parameter | Hexa Lines | Hexa Fit | Hexa Sort | Hexa Merge |
| --- | --- | --- | --- | --- |
| `TCell` | `TileColor` | `PieceId` | `ColorStack` | `NumberTile` |
| `TMove` | `PlacePiece` | `FitMove` (`PlaceFitPiece`, `RemoveFitPiece`, `RotateFitPiece`) | `PlaceStack` | `Slide` |
| `TState` | `LinesState` | `FitState` | `SortState` | `MergeState` |
| `TPiece` | `ColoredPiece` | `FitPiece` | `ColorStack` | `NumberTile` |

The statement suggests `int` as the cell of Hexa Merge. We use `NumberTile` because a Dart `int` cannot implement `IMergeable`.

### Bounded generics and why

| Type | Bound | Why |
| --- | --- | --- |
| `HexBoard<TCell>` | `TCell extends Object` | `cellAt` answers an `Optional<TCell>`, so an empty cell is `Optional.empty()` and never a cell that holds `null` |
| `IHexIterator<T>` | `T extends Object` | `next` answers `Optional<T>`: the end of a walk is empty, not `null` |
| `IPieceSource<TPiece>` | `TPiece extends Object` | `next` answers `Optional<TPiece>`: an exhausted source is empty |
| `IGameState<TCell>` | `TCell extends Object` | A state holds a `HexBoard<TCell>`, so it inherits the bound |
| `IGameRules`, `GameRulesTemplate`, `GameEngine`, `GameSession` | `TState extends IGameState<TCell>` (and `TCell extends Object`) | The engine can ask any state for its board without knowing the variant. Without the bound it would need an `if` per variant |
| `GameVariantFactory` | the same bounds, and `TPiece extends Object` | It builds the rules and the piece source, so it repeats their bounds |
| `IMergeable<T>` | `T extends IMergeable<T>` | Merging two cells of a type gives a cell of the same type (two `NumberTile`s give a `NumberTile`) |
| `MergeSlider<TCell>` | `TCell extends IMergeable<TCell>` | The slider asks two cells whether they merge, and merges them, without knowing the variant (the example of the statement) |
| `Optional<T>` | `T extends Object` | Forbids `Optional<int?>`, so absence has one single form |
| `Result<T, E>` | `E extends Object` | A failure always carries a reason. `T` stays open, so `Result<void, E>` works |
| `IVariantModule` and `VariantWiring.register` | the engine's bounds, and `TMove extends Object` | The compiler checks that the parts of one variant (rules, serializer, mappers) fit together. `TMove` gets a bound here because the gesture mapper answers an `Optional<TMove>`, which never holds null |
| [`GestureCheck`](packages/hexa_adapters/lib/src/presentation/game/gesture_check.dart) | `TMove extends Object` | Same reason: it keeps the moves that the gesture mapper answered in a map and sends them to `CheckMoves`, and a move is never null |

`TMove` has no bound in the engine: it only passes the move to the rules. Layers 2 and 3 repeat the engine's bounds where they pass these types along, and add `TMove extends Object` where a mapper uses it; their tables are in [`hexa_application`](packages/hexa_application/README.md#bounded-type-parameters) and [`hexa_adapters`](packages/hexa_adapters/README.md#bounded-type-parameters).

## Design Patterns

Only patterns that exist in the code are listed.

| Category | Pattern | Where | Why |
| --- | --- | --- | --- |
| Creational | **Abstract Factory** (mandatory) | [`GameVariantFactory`](packages/hexa_engine/lib/src/contracts/game_variant_factory.dart), e.g. [`HexaMergeFactory`](packages/hexa_variants/lib/src/hexa_merge/hexa_merge_factory.dart) | A variant needs a matching family (shape, pieces, rules, scoring). Rules of one game are never mixed with the scoring of another |
| Creational | Builder | [`SortLevelBuilder`](packages/hexa_variants/lib/src/hexa_sort/sort_level.dart), [`FitLevelBuilder`](packages/hexa_variants/lib/src/hexa_fit/fit_level.dart) | Build a level step by step from a JSON file and check it once, at the end |
| Structural | Decorator | [`LoggingDecorator`](packages/hexa_adapters/lib/src/decorators/logging_decorator.dart), [`ErrorHandlingDecorator`](packages/hexa_adapters/lib/src/decorators/error_handling_decorator.dart), [`ListeningGameSessionRepository`](packages/hexa_adapters/lib/src/repositories/listening_game_session_repository.dart), [`BonusMultiplierScoring`](packages/hexa_engine/lib/src/reusable/bonus_multiplier_scoring.dart) | Add behaviour to a use case, a repository or a scoring policy without editing it (`ListeningGameSessionRepository` plugs the audio listeners into every saved game) |
| Structural | Adapter | [`ViewModelNotifier`](lib/frameworks/platform/view_model_notifier.dart) | Adapts our `IObservable` to Flutter's `ChangeNotifier` |
| Structural | Composite | [`CompositeLevelSource`](packages/hexa_adapters/lib/src/levels/composite_level_source.dart) | The bundled levels and the server's levels are used as one source |
| Structural | Facade | [`AudioFacade`](packages/hexa_adapters/lib/src/audio/audio_facade.dart) | One simple interface over music, effects and the two mute switches |
| Behavioural | **Strategy** (mandatory) | [`IGameRules`](packages/hexa_engine/lib/src/contracts/game_rules.dart), [`IScoringPolicy`](packages/hexa_engine/lib/src/contracts/scoring_policy.dart), [`IPieceSource`](packages/hexa_engine/lib/src/contracts/piece_source.dart), [`IProgressModel`](packages/hexa_engine/lib/src/capabilities/progress_model.dart), [`IStateSerializer`](packages/hexa_adapters/lib/src/serializers/state_serializer.dart), [`ITurnAnimationMapper`](packages/hexa_adapters/lib/src/presentation/mappers/turn_animation_mapper.dart), [`IIdleHintMapper`](packages/hexa_adapters/lib/src/presentation/mappers/idle_hint_mapper.dart), [`ILeaderboardSubmission`](packages/hexa_adapters/lib/src/http/leaderboard_submission.dart) | Everything that changes between games is an interchangeable class, with no `if` on the variant |
| Behavioural | Template Method | [`GameRulesTemplate.playTurn`](packages/hexa_engine/lib/src/contracts/game_rules_template.dart) | The order validate → apply → resolve → evaluate is written once |
| Behavioural | State | [`ISessionPhase`](packages/hexa_engine/lib/src/session/session_phase.dart) (`PlayingPhase`, `PausedPhase`, `FinishedPhase`) | Pause and finish without an `if` per phase; paused time never counts |
| Behavioural | Observer | [`GameEngine`](packages/hexa_engine/lib/src/session/game_engine.dart) with [`IGameEventListener`](packages/hexa_engine/lib/src/capabilities/game_event_listener.dart), [`AudioEventListener`](packages/hexa_adapters/lib/src/audio/audio_event_listener.dart) | Sound reacts to game events and the engine does not know about sound |
| Behavioural | Memento | [`GameSnapshot`](packages/hexa_engine/lib/src/turn/game_snapshot.dart), [`MoveHistory`](packages/hexa_engine/lib/src/session/move_history.dart) | Undo, redo and continue a game from immutable snapshots |
| Behavioural | Iterator | [`IHexIterator`](packages/hexa_engine/lib/src/board/hex_iterator.dart) | Walk the board by cells, axes, rings and neighbours without showing how it stores them |
| Other | Null Object | [`OfflineServer`](packages/hexa_adapters/lib/src/offline/offline_server.dart), [`NoTurnAnimations`](packages/hexa_adapters/lib/src/presentation/mappers/turn_animation_mapper.dart), [`NoIdleHint`](packages/hexa_adapters/lib/src/presentation/mappers/idle_hint_mapper.dart) | An app without a server answers `offline` at once, and a game without animations or hints answers "nothing to show"; nobody who asks has to check for it |

Two things that look like patterns, and what we claim about them:

- `AppComposition` is built once and passed to whoever needs it, with no `getInstance()`. Nothing in the language stops a second instance, so we call it a composition root, not a Singleton.
- [`PerOwnerCommand`](packages/hexa_adapters/lib/src/decorators/per_owner_command.dart) has the same port as the use case it forwards to and picks that use case by account when the command starts. It is a small wrapper, not a textbook Proxy or Decorator.

### Representative code snippets (mandatory patterns)

**Abstract Factory** ([`GameVariantFactory`](packages/hexa_engine/lib/src/contracts/game_variant_factory.dart)) builds a consistent family of shape, piece source, rules, and scoring policy for any variant without exposing concrete types to the engine:

```dart
abstract class GameVariantFactory<TCell extends Object, TMove,
    TState extends IGameState<TCell>, TPiece extends Object> {
  GameSession<TCell, TMove, TState> createSession({
    required int seed,
    required DateTime startedAt,
  }) { ... }

  @protected IBoardShape createShape();
  @protected IPieceSource<TPiece> createPieceSource(IRandomSource random);
  @protected IGameRules<TCell, TMove, TState> createRules(
    IBoardShape shape, IPieceSource<TPiece> pieces, IRandomSource random,
  );
  @protected IScoringPolicy<TState> createScoring();
}
```

**Strategy** ([`IGameRules`](packages/hexa_engine/lib/src/contracts/game_rules.dart) and [`IScoringPolicy`](packages/hexa_engine/lib/src/contracts/scoring_policy.dart)) lets [`GameEngine`](packages/hexa_engine/lib/src/session/game_engine.dart) run turns and score any variant with zero variant conditionals:

```dart
abstract interface class IGameRules<TCell extends Object, TMove,
    TState extends IGameState<TCell>> {
  TState initialState();
  Result<ResolvedTurn<TState>, RejectionReason> playTurn(
    TState state, TMove move, Duration elapsed,
  );
  Result<void, RejectionReason> check(TState state, TMove move);
}
```

Not used: GoF Command (undo is solved with Memento), Prototype and Visitor. The reasons are in [`docs/DESIGN_DECISIONS.md`](docs/DESIGN_DECISIONS.md#8-design-patterns).

## SOLID Principles

**S — Single Responsibility.** Each class has one reason to change. The rules decide what a move does, the scoring policy gives points, the engine runs the turn, the repository saves, the painter draws. [`GameEngine`](packages/hexa_engine/lib/src/session/game_engine.dart) only connects the first two:

```dart
GameEngine(this._rules, this._scoring);   // rules play the turn, scoring scores it
```

**O — Open/Closed.** A new game is new classes, and one line in [`variants.dart`](lib/frameworks/di/variants.dart) registers it; the engine, the use cases, the aspects and the screens do not change. The rest (its texts, the barrel exports, maybe a sound row or level files) is listed in the guide. A rule change is configuration, for example a bigger board: `HexaLinesFactory(radius: 5)`. The step-by-step example is [`docs/EXTENSIBILITY.md`](docs/EXTENSIBILITY.md).

**L — Liskov Substitution.** Any `GameVariantFactory` can stand in for another. One contract suite runs the same promises on every variant (same seed and moves give the same game; a restored game plays the same next turn). A fifth variant adds one call to it. See [`variant_factory_contract_test.dart`](packages/hexa_variants/test/shared/variant_factory_contract_test.dart):

```dart
runContract(
  name: 'Hexa Merge',
  gameId: const GameId('hexa-merge'),
  factory: () => const HexaMergeFactory(),
  nextMove: firstLegalSlide,
);
```

The engine has no conditional on the variant type; a test ([`no_variant_conditionals_test.dart`](packages/hexa_engine/test/architecture/no_variant_conditionals_test.dart)) scans it.

**I — Interface Segregation.** Undo, redo and the stopwatch are separate small interfaces, and a session offers them only if its variant has them. Hexa Lines has no undo, so it has no undo object at all. See [`IUndoable`](packages/hexa_engine/lib/src/capabilities/undoable.dart) and [`VariantCapabilities`](packages/hexa_engine/lib/src/session/variant_capabilities.dart):

```dart
VariantCapabilities({
  this.undo = const Optional.empty(),   // the undo policy, empty when there is no undo
  this.redo = false,
  this.timed = false,
});
```

Level unlocking is also a separate interface (`ILevelUnlockPolicy`), implemented only by the progress model of the variants with levels.

**D — Dependency Inversion.** Use cases depend on ports of their own layer, never on a database or a plugin. [`ApplyMoveUseCase`](packages/hexa_application/lib/src/game/apply_move_use_case.dart) receives:

```dart
final IGameSessionRepository<TCell, TMove, TState> _sessions;
final FinishedGameRecorder<TCell, TMove, TState> _recorder;
final IClock _clock;
```

Layer 3 implements the repository over `IKeyValueStore`, and layer 4 implements that one with `shared_preferences`. The composition root chooses which one to use.

## AOP

Cross-cutting concerns are **decorators over the generic use cases**, written without any AOP library. Every use case implements one of two generic ports, `ICommandService<TCommand, TResponse>` or `IQueryService<TQuery, TResult>`. So one decorator wraps any use case, and an aspect added once serves the four variants.

Two aspects exist:

| Aspect | What it does |
| --- | --- |
| [`LoggingDecorator`](packages/hexa_adapters/lib/src/decorators/logging_decorator.dart) | Logs what came in, what came out and how long it took. For a game move, [`ActiveGameLogFormatter`](packages/hexa_adapters/lib/src/decorators/active_game_log_formatter.dart) writes the board after the move, for any variant |
| [`ErrorHandlingDecorator`](packages/hexa_adapters/lib/src/decorators/error_handling_decorator.dart) | An unexpected exception becomes an error value, so the app shows a message and keeps running. A network failure is retried once, and only where repeating is safe (`Login`, `SyncProgress`, `SyncLeaderboard`, `GetLeaderboard`; not `RegisterUser`) |

[`UseCaseAspects`](packages/hexa_adapters/lib/src/decorators/use_case_aspects.dart) is the one place that wraps a use case, in a fixed order:

```dart
LoggingDecorator.command(
  ErrorHandlingDecorator.command(inner, ...),
  ...
)
```

The chain that the composition root builds for a game move, the same for every variant ([`variant_wiring.dart`](lib/frameworks/di/variant_wiring.dart)):

```text
LoggingDecorator ─▶ ErrorHandlingDecorator ─▶ PerOwnerCommand ─▶ ApplyMoveUseCase
                                                                       │
                                    ListeningGameSessionRepository ◀───┘
                                      (tells the sound listener)
                                          └▶ LocalGameSessionRepository ─▶ IKeyValueStore
```

`PerOwnerCommand` builds the use case for the account that is the owner when the move starts, so the result of a game goes to the right progress.

The use cases that belong to no game (login, sync, leaderboard, levels, settings) get the same two decorators in [`app_use_cases.dart`](lib/frameworks/di/app_use_cases.dart). No use case contains a call to the logger.

There is no authorization or cache decorator, on purpose: the token and its refresh live in `HexaApiClient`, because refreshing needs the HTTP exchange, and the server caches the leaderboard (see [`docs/DESIGN_DECISIONS.md`](docs/DESIGN_DECISIONS.md), X1).

## Getting Started

### Install the APK on an Android phone

This is the main way to try the app. The release workflow (`release.yml`) builds and publishes the APK automatically on the Releases page whenever a team member pushes a `v*` tag (such as `v1.0.0` or `v1.2.0`).

1. Open the [Releases page](https://github.com/hexablock-grupo2/hexablock-app/releases) and download `hexablock-suite-<version>.apk` from the newest release (tags with `-rc` are release candidates). `SHA256SUMS` is next to it: check it with `sha256sum -c SHA256SUMS`.
2. **If an older test version is installed, uninstall it first.** Each release is signed with a debug key made on the build machine, so a newer APK does not install over an older one. Uninstalling deletes the games saved on that phone.
3. Open the file on the phone and allow "install unknown apps" for your browser or file manager when Android asks.
4. Start **HexaBlock**.

Offline or online: a release talks to the server only if it was built with an `API_BASE_URL`. A build without it is an offline build: all four games work, the progress stays on the phone, the account and the leaderboard buttons are not shown on the home screen, and Settings says "This is an offline build".

### Run from the source

Prerequisites: Flutter 3.50.2 (stable, with Dart 3.14.2). To run on a phone or an emulator you also need the Android SDK. Every command below uses `flutter` from your `PATH`.

```bash
git clone https://github.com/hexablock-grupo2/hexablock-app.git
cd hexablock-app
flutter pub get        # also generates the translations (l10n.yaml)
flutter devices        # list the phones, emulators and browsers
flutter run -d <device-id>
```

This starts the **offline** app: with no `API_BASE_URL` there is no server and nothing waits for one. Web: `flutter run -d chrome`.

To use the hosted API (an address must start with `https://`; an invalid one makes the app work offline and logs why):

```bash
flutter run -d <device-id> --dart-define=API_BASE_URL=https://hexablock-api.vercel.app
```

To build a release APK yourself (needs the Android SDK; otherwise CI builds it when a `v*` tag is pushed, see [`release.yml`](.github/workflows/release.yml)):

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://hexablock-api.vercel.app
```

Checks used before every pull request:

```bash
flutter analyze --fatal-infos
dart format --output=none --set-exit-if-changed .
```

## Running Tests

```bash
flutter test                           # the app: widgets, navigation, the whole app with fake plugins
cd packages/hexa_engine && dart test   # one pure Dart package (same for the other four)
```

Test types:

| Type | Where | What |
| --- | --- | --- |
| Unit | `packages/*/test` | Entities, rules and scoring of each variant, use cases with stub ports and a fixed clock, serializers, repositories over an in-memory store. The engine is tested with a **fake cell type**; randomness uses a **fixed seed** |
| Integration | [`test/frameworks/di`](test/frameworks/di), `packages/hexa_adapters/test` | The real composition root with fake plugins and a fake server: play a game, hear its sound, close and reopen the app, log in, sync. The adapters run against a fake HTTP client |
| Widget / UI | [`test/frameworks`](test/frameworks) | Screens, navigation, the board layout and painter (the layout test fits the biggest Hexa Fit figure) and the translations |
| Architecture | `*/test/architecture` | The dependency rule, no variant conditionals in the engine, one contract suite entry per variant |
| Contract between variants | [`variant_factory_contract_test.dart`](packages/hexa_variants/test/shared/variant_factory_contract_test.dart) | The same promises on every factory |

Contract tests against the API (Pact) are planned; there are none in this repository yet.

Tests follow AAA (Arrange, Act, Assert) and are named `should_<expected>_when_<condition>`.

CI runs on every pull request: [`flutter-app.yml`](.github/workflows/flutter-app.yml) (format, analysis, tests, web build, debug APK), [`dart-packages.yml`](.github/workflows/dart-packages.yml) (format, analysis, tests and a coverage gate for each package; a package without tests fails) and [`commitlint.yml`](.github/workflows/commitlint.yml).

Coverage gates per package (minimum today, goal): `hexa_common` 90 (95), `hexa_engine` 85 (90), `hexa_variants` 85 (90), `hexa_application` 80 (85), `hexa_adapters` 75 (80). The app is not gated.

Verified test counts across the workspace: `hexa_common` 26, `hexa_engine` 322, `hexa_variants` 282 (tested on CI Linux; barrel export check uses `/` paths), `hexa_application` 155, `hexa_adapters` 1,075, and the Flutter app 1,173 (**3,033** total).

## AI Usage Documentation

See [`AI_USAGE.md`](AI_USAGE.md).

## Contributing

See [`CONTRIBUTING.md`](CONTRIBUTING.md). In short:

- `main` is protected. Work on a short-lived branch named `<type>/<short-description>` and open a pull request.
- Commits follow Conventional Commits in English (`feat(engine): add generic HexBoard`), checked by `commitlint` in CI.
- `main` needs one approval and is merged with **rebase and merge** only (linear history). The rules of `main` (checked with the GitHub API) also require resolved conversations, dismiss an approval when new commits are pushed, require the branch to be up to date, and require the `commitlint` check. Green `dart-packages` and `flutter-app` checks are the team's own rule, not enforced by GitHub (see M-07 in [`docs/KNOWN_ISSUES.md`](docs/KNOWN_ISSUES.md)).
- Every code change comes with its tests, and AI help is recorded in `AI_USAGE.md`.

## License

[MIT](LICENSE). The sound effects and the levels were made by the team; the three music tracks are CC0 works by other authors. See [`docs/THIRD_PARTY_NOTICES.md`](docs/THIRD_PARTY_NOTICES.md).
