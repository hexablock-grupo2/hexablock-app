# Client design decisions

The current design of the game client (`hexablock-app`): what the team has decided, why, and what is still open. The class diagram shows the same design class by class: open [`diagrams/viewer.html`](diagrams/viewer.html) and click a class to see its relations. Known problems and questions for the professor are in [`KNOWN_ISSUES.md`](KNOWN_ISSUES.md).

- **Status:** **Decided** = agreed by the team. **Proposed** = recommended; the team still has to confirm it. **Open** = waiting for the professor or a team discussion.
- **§** refers to a section of the project statement.
- **Last updated:** 2026-12-12. The unified class diagram is drawn from the code and checked against it (see ADR-0003).

## 1. What matters most

The statement grades one generic engine, not four games (§2). When time is short, this is the order of priority:

1. A generic engine, with the four variants as instances of it.
2. Being able to show live where a fifth variant goes without touching the engine (§3.1).
3. Every team member can explain the generics and the split between engine and variants (§7).
4. Complete documentation: README, diagrams, `EXTENSIBILITY.md` and `AI_USAGE.md`.
5. Everything else (sound, languages, sync) in the simplest version that meets the statement.

## 2. Code structure

| ID | Decision | Why | § | Status |
| --- | --- | --- | --- | --- |
| S1 | Five places, one per layer: `packages/hexa_engine` (generic engine, layer 1), `packages/hexa_variants` (the four variants, layer 1, depends on `hexa_engine`), `packages/hexa_application` (layer 2), `packages/hexa_adapters` (layer 3) and `lib/frameworks/` (layer 4). `lib/main.dart` and `lib/frameworks/di/` are the composition root. Besides them, `packages/hexa_common` holds the language-level helpers that every layer may use (D14). | The pure Dart packages let the compiler enforce the dependency rule: the engine cannot import a variant, and no inner layer can import Flutter. | §3.4 | Decided by the team (ADR-0002 is still Proposed) |
| S2 | Importing a package that `pubspec.yaml` does not declare is an analysis error, and CI fails on any analyzer message. | Without this, a forbidden import is only a hint. | §3.4 | Decided |
| S3 | `packages/hexa_adapters` stays pure Dart: its `pubspec.yaml` has no Flutter, and an architecture test (`test/architecture/dependency_rule_test.dart`) scans its imports. | View models are tested without Flutter. What needs Flutter or the device is reached through the interfaces of layer 3 (see F4). | §3.4 | Decided |
| S4 | No dependency-injection container: everything is wired by hand in the composition root. | Fewer libraries to explain; it is what the course material teaches (Seemann, ch. 4). | §3.4 | Proposed |
| S5 | Each variant's mappers (cell view, gesture, panel, turn animations) and its `IVariantModule` go in `packages/hexa_adapters/lib/src/variants/<variant>/`. Its state serializer and its level reader are one file each in `serializers/` and `levels/`, next to those of the other variants. | Adding Hexa Fill means adding files and one module, not editing existing ones. | §3.1 | Proposed |

## 3. Domain (layer 1)

| ID | Decision | Why | § | Status |
| --- | --- | --- | --- | --- |
| D1 | The board and the game state are immutable: every move returns a new state. | Undo means going back to the previous snapshot, and tests compare before and after. | §3.2, §5.1 | Decided |
| D2 | The domain imports nothing external: no Flutter, JSON, clock or logger. Time comes in as data (`at: DateTime`), and colours are the project's own enum. | The statement requires a domain that is tested in total isolation. | §3.4 | Decided |
| D3 | One generic board, `HexBoard<TCell>`, in axial coordinates (`HexCoord`). Board shapes are classes (`HexagonShape`, `FigureShape`). Traversals go through `IHexIterator<T>` (`AxisLineIterator`, `NeighborIterator`, `RingIterator`), which `HexBoard` creates. | The board is written once for the four variants, and nobody outside sees its internal map. | §3.1, §3.3 | Decided |
| D4 | A turn is a Template Method: `GameRulesTemplate.playTurn` always runs validate → apply → resolve → evaluate. Each variant implements the steps, and `resolve` is a hook that does nothing by default. The engine and the factories depend on the `IGameRules` interface, which the template implements. | The order of a turn is fixed in one place, and the statement names `IGameRules`. | §3.1, §3.3 | Decided |
| D5 | The engine scores the turn (`IScoringPolicy`) and notifies listeners (`IGameEventListener`). Rules do not score. | Changing the scoring means changing one class, without touching rules or engine. | §3.1 | Decided |
| D6 | Each variant has a factory (`GameVariantFactory`) that builds a matching family: shape, random source, piece source, rules, scoring and star rating. The factories of Lines, Sort and Merge receive the scoring policy in the constructor, with the standard one as default. Fit's factory has no such parameter: it builds `FitScoring` from the thresholds of its level. | Rules of one variant can never be mixed with the scoring of another. "Another scoring policy" in the defense, for Lines, Sort or Merge, is an argument in the registration line (see `docs/EXTENSIBILITY.md`); in Fit it is the level file or `FitScoring`. | §3.3 | Decided |
| D7 | Randomness is injected (`IRandomSource`) with a seed. | The statement requires reproducible, testable randomness. | §1.4, §3.6 | Decided |
| D8 | The Hexa Merge cell is `NumberTile`, not `int`, with the bounded generic `IMergeable<T extends IMergeable<T>>`. | In Dart, `int` cannot implement an interface. | §3.1 | Decided |
| D9 | `GameId` is an open value class, not an enum. | With an enum, a fifth variant would have to edit it. | §3.2 | Decided |
| D10 | The game session uses State: `PlayingPhase`, `PausedPhase` and `FinishedPhase`. A single finished phase keeps the outcome. The phases compute the played time, so time spent paused never counts. | Pausing without an `if` per phase; paused time must not count for Hexa Fit's stars. | §3.3, §5.1 | Decided |
| D11 | Undo and redo use Memento: `GameSnapshot` and `MoveHistory`. How much can be undone is a strategy: `LimitedUndo(moves: 1, uses: 1)` for Merge (the last move, once per game), `UnlimitedUndo` for Fit. Undo does not rewind the random generator (team decision), so in Merge the next new tile after an undo can be different. | The state is immutable, so undo is the previous snapshot for all four variants. Command would need the inverse of every move. | §3.3, §5.1 | Decided |
| D12 | Optional capabilities instead of type checks: the session offers `Optional<IUndoable>`, `Optional<IRedoable>` and `Optional<ITimed>`. Lines and Sort have no undo. | Nobody asks "which variant are you?" (ISP). | §3.2 | Decided |
| D13 | Progress is a strategy: `IProgressModel.record`, with `HighScoreProgressModel` (Lines, Merge) and `LevelsProgressModel` (Fit, Sort). Level unlocking is a separate interface, `ILevelUnlockPolicy`, implemented only by `LevelsProgressModel`. | The endless mode does not have to implement a method it never needs (ISP). | §3.1, §3.2 | Decided |
| D14 | No nullable types in public signatures: `Optional<T>` for normal absence, `Result<T, E>` for failures with a reason. Both live in `packages/hexa_common`, a package with no dependencies that every layer may use. It only holds helpers that would make sense in any Dart project; game concepts stay in the domain. | The team considers them a better alternative to nullable types (`?`): absence and failure are part of the type, and the caller has to handle both cases. They are not game concepts, so no layer has to import the domain to use them. | — | Decided |
| D15 | Every `GameEvent` has a neutral `name()`, and the audio listener maps names to sounds with a table. The table holds the sounds heard at once (today only the refused move); the sounds inside a turn are cues of its animation (see F9). | A new variant adds rows to the table instead of editing the listener (OCP). | §3.2, §3.3 | Decided |
| D16 | The engine reports facts, never animations. `MergeSlider` records where each tile went (`SlideOutcome.moves`, a list of `CellSlide`) and `MergeRules` reports it as the event `TilesSlid`. `PiecePlaced` also carries its cells and colour, and Fit reports `FitPieceTurned`. | The slider already computed the paths; we only stopped throwing them away. **Rejected:** working the movement out in the screen by comparing the old and new board, because a Lines piece that completes a line leaves its cells empty before and after, so the comparison shows nothing. | §3.1 | Proposed |
| D17 | `IGameRules.check(state, move)` asks whether a move is allowed, without playing it. `GameRulesTemplate` implements it as `validate`, the first step of the turn; `GameEngine.check` and `GameSession.check` pass it on. It sends no events and uses no random numbers. | The rule is written once and the screen cannot disagree with the engine. **Rejected:** running `playTurn` and throwing the result away: it uses up random numbers, so the next piece would change. | §3.1, §3.3 | Proposed |

## 4. Application (layer 2)

| ID | Decision | Why | § | Status |
| --- | --- | --- | --- | --- |
| A1 | Two generic input ports, `ICommandService<TCommand, TResponse>` and `IQueryService<TQuery, TResult>`. One use case per action, never one per game. | One decorator serves every use case and the four variants. | §3.4, §3.5 | Decided |
| A2 | Use cases: `StartGame`, `ApplyMove`, `UndoMove`, `RedoMove`, `SetPaused`, `GetActiveGame`, `SyncProgress`, `SyncLeaderboard`, `GetLeaderboard`, `GetLevelSelection`, `ResetProgress`, `Login`, `Logout`, `GetAuthStatus`, `RegisterUser`, `GetUserSettings`, `ChangeLanguage`, `SetSoundMuted`, `SetMusicMuted`, `SetSoundVolume`, `SetMusicVolume`, `ChooseMusic`, `ChooseTheme`, `GetAvailableThemes`, `CheckThemeUnlocks` and `CheckMoves`. Recording a finished game's result is not a use case: it is a step after each move (`FinishedGameRecorder`), so no screen can call it alone. | The ones the statement names, plus those the minimum features and theme progression need. | §3.4, §5.1 | Decided |
| A3 | Output ports live in layer 2: repositories (`IGameSessionRepository`, `IProgressRepository`, `ISettingsRepository`, `IThemeUnlockRepository`, `ILevelRepository`, `IAuthTokenRepository`), gateways (`IRemoteProgressGateway`, `ILeaderboardGateway`, `IAuthGateway`), `IClock`, `ILogger` and `IAudioControl`. Storage ports are named *Repository*. | Use cases depend only on ports of their own layer; the naming follows the professor's whiteboard. | §3.4 | Decided |
| A4 | Use cases return `Result<T, AppError>` (asynchronous) instead of throwing. `AppError` belongs to layer 2. | A failure is part of the signature. | §3.4 | Decided |
| A5 | Use cases never return the game session or the player progress. Query responses may carry immutable domain values (board, score, ids). A DTO exists only when there is something to convert. | The objects with behaviour stay inside; simple data is not copied for nothing. | §3.4 | Decided (question Q1 to the professor) |
| A6 | "Continue game": one repository, `IGameSessionRepository`, saves the active session after every command, with one state serializer per variant. A restored game starts paused. The previous states (the undo history) are not saved, only how many undos were used. The seed to continue is saved, so the next random pieces are the same as if the app had stayed open. | The statement asks for the serialization of each variant's state in layer 3. | §3.4, §5.1 | Decided |
| A7 | The events of a turn travel in the answer of the use case: `ActiveGameResponse.events`, filled only by `ApplyMoveUseCase`. The answers of undo, redo, pause and a retried save carry none. | The answer arrives exactly when the new board does. **Rejected:** a listener, like the audio one: it hears the events before the move is saved and before the screen knows the new board, so a failed save would animate a move the screen never shows. | §3.4 | Proposed |
| A8 | The move check is a query: `CheckMoves<TMove>` and `CheckMovesUseCase` take a list of moves and answer a list of yes or no, from `GameSession.check`. It saves nothing and sends no events. | The view model reaches the rules only through a use case, as for every other action, so the decorators (logging, errors) apply to it too. **Rejected:** a rules call from the screen or the view model, which would put game rules in a widget: the screens talk to view models only. | §3.4 | Proposed |

## 5. Cross-cutting concerns (AOP)

| ID | Decision | Why | § | Status |
| --- | --- | --- | --- | --- |
| X1 | Two decorators over the two input ports, without any library: `LoggingDecorator` and `ErrorHandlingDecorator` (an unexpected exception becomes an error value, and a failure to reach the server is retried only where repeating is safe). `UseCaseAspects` wires them in a fixed order: logging outside, error handling inside, so the log shows the final result. There is no authorization decorator: the token and its refresh live in `HexaApiClient`, because the refresh needs the HTTP exchange, and a gateway without a token sends nothing. There is no caching decorator: the server caches the leaderboard. | Business code has no logging calls, and each aspect applies to every use case and variant. | §3.5 | Decided |

## 6. Adapters and frameworks (layers 3 and 4)

| ID | Decision | Why | § | Status |
| --- | --- | --- | --- | --- |
| F1 | One game screen, one board painter (`CustomPainter`) and one `IGameViewModel` for the four variants. Each `PlayableVariant` creates its own view model. | Rendering is part of what is shared; duplicating it fails the "one engine" rule. | §2, §3.1 | Decided |
| F2 | View models are plain Dart and answer `Result<…, AppError>` (asynchronous). Flutter's `ChangeNotifier` appears only in a layer 4 bridge. | View models are tested without Flutter. | §3.4 | Decided by the team (ADR-0004 is still Proposed) |
| F3 | Screens in layer 4: welcome, home, level selection, game, pause menu, result, settings, login and leaderboard. The pause button, or the app going to the background, pauses the game. | Welcome entry into the variant menu and the minimum features (§5.1). | §5.1 | Decided |
| F4 | Layer 3 stays pure Dart. What needs Flutter or the device sits behind an interface of layer 3 (`IKeyValueStore`, `ISecureKeyValueStore`, `ISoundPlayer`, `IAssetReader`) that layer 4 implements with the plugin. A pure Dart library, `package:http`, is used directly by layer 3 (`HexaApiClient`). This replaces the earlier "one hop" idea (adapters use the plugin directly, as on the professor's whiteboard), which the team reversed on 2026-12-10. | A plugin in layer 3 would make it depend on Flutter, and its tests would need Flutter. See ADR-0002. | §3.4 | Decided by the team (ADR-0002 is still Proposed; the professor's view is still open, see Q4) |
| F5 | Libraries: `http` in layer 3 (pure Dart); in layer 4, `shared_preferences` (local data), `flutter_secure_storage` (tokens) and `audioplayers`; and `flutter_localizations` with ARB files (Spanish and English). | Common and small. Versions and licences are in `THIRD_PARTY_NOTICES.md` (the direct dependencies are checked; the transitive ones are not). | §5.1 | Decided |
| F6 | Offline first: the game is always played and saved on the device. When online, progress syncs and keeps the best result from each side (`PlayerProgress.merge`). | The professor asked for offline and online play; keeping the best avoids hard conflicts. | §5.1 | Decided |
| F7 | Levels: the 15 Fit and 10 Sort levels ship as JSON in the app (`AssetLevelSource`), and downloaded levels are cached (`CachedRemoteLevelSource`). `CompositeLevelSource` combines both. Each level has a common part plus a section per game, and builders validate it. | The app works offline, and the backend can add levels. | §5.1, §5.2 | Decided |
| F8 | A turn animation is plain data. `ITurnAnimationMapper` (layer 3) turns the state before, the events and the state after into a `TurnAnimation`: what each cell looks like and when, pieces that travel, effects on cells, and sound cues, in milliseconds. One layer in the shared board view plays it over the old board and then draws the real board. An animation never holds the game's state: a new move, undo, pause or leaving just ends it. | A mistake in an animation can never leave a wrong board, and the player can act at any moment. **Rejected:** locking the board until the animation ends: the player would wait, and the animation would be the one that holds the state. | §3.1 | Proposed |
| F9 | A sound is either a cue of the animation or a row of the audio table (Observer), never both for the same event. The animation's cues carry the sounds inside a turn; a module's `sounds()` keeps what is heard at once and has no animation (the refused move). A test plays seeded games and checks that no event of a turn with cues also has a row in the table, and that every event is voiced in one of the two. | A sound heard twice is a bug that nobody sees in a code review. **Rejected:** playing every sound from the table and starting the animation separately: the sounds would not line up with the steps. | §3.3 | Proposed |
| F10 | The animations of a game live in its own folder in layer 3 (`variants/<game>/`), next to its other mappers, and the module supplies them with `animations()`. `IVariantModule` is the Abstract Factory of the family of mappers; the animation and the idle hint (F14) are two more products. A game that does not animate answers `NoTurnAnimations`, and one without a hint answers `NoIdleHint`. | A fifth game is new files plus one registration line, as before. We changed the module interface once, now. **Rejected:** a list of animations in the shared code, one `switch` per game: it breaks the rule of no conditionals on the variant. | §3.1 | Proposed |
| F11 | Less motion follows the phone's setting (`MediaQuery.disableAnimationsOf`): the tiles jump to place, with no squash, bump or confetti. The order, the sounds and the "+N" points stay. | Players who ask the phone for less motion get it in every game with no extra setting. **Rejected:** a switch of our own in the settings screen: a second place for the same choice. | §5.1 | Proposed |
| F12 | Themes are data and progression rewards. `HexaTheme` holds the colours, the cell finish (`showMarks` off by default for clean faceted cells), the board cues, the texture and the tile colours, and `hexaThemes` lists them (`Dark Mode`, `Light Mode`, `Paper`, `Neon`, `Candy`, `Pixel`). Both default modes are unlocked from the start; the extra four are unlocked per variant milestone (`ThemeUnlockRule`), evaluated live on score updates or game end (`CheckThemeUnlocks`), persisted via `IThemeUnlockRepository`/`LocalThemeUnlockRepository` over `IKeyValueStore`, and announced with `AlertLayer`. | A new theme is one entry in `hexaThemes`, its localized label, and an optional rule in `themeUnlockRules()`. **Rejected:** a class or a `switch` per theme in the painters or Flutter imports in `hexa_adapters`. | §5.1 | Decided |
| F13 | The music is played by `SeamlessMusic`, an `AudioBackend` that uses one `LoopBackend` player per loop. It overlaps the end of a track with its start by 4 seconds, and 0.5 seconds when the track changes. A track shorter than 20 seconds repeats with no overlap, and if an overlap cannot be made the music goes on as a plain loop. | The overlap logic is tested with a fake player, and the plugin class stays small. **Rejected:** putting the overlap inside `AudioplayersBackend`: it would be tied to the plugin and hard to test without a device. | §5.1 | Proposed |
| F14 | An idle hint is plain data. `IIdleHintMapper` (layer 3, one per game, supplied by `IVariantModule.hints()`) gets the state and the `AllowedGestures` that the game answered, and returns an `IdleHint`: a tray item to shake, cells to light, swipes to point at, whether the turn buttons pulse. `GameViewModel.idleHint()` shows nothing while the game is busy, paused or over, or if the mapper fails. In layer 4, `IdleHintController` decides when to show it (after 5 seconds without a touch, for 2.6 seconds, again after 8, at most 3 times until a move, hidden by any touch) and the tray item, the turn buttons and the board draw it; the screen asks nothing about the game. | The hint reads what the game allows, so a hinted move is one the game accepts and no mapper decides legality (Hexa Lines only counts the lines that a placement completes, to pick the best one). **Rejected:** each hint mapper working out for itself which moves are legal: it would copy the rules of the game into layer 3. | §3.1 | Proposed |
| F15 | A carried piece shows where it lands with an outline whose **shape** tells the answer: a solid green line when the game would accept it and a dashed red line when it would not. `OutlinePainter` draws it from the answer in `GameScreenState.allowed`; the colours are `BoardCues` of the theme, with a dark edge so they show on any cell. | A player who cannot tell green from red still reads solid against dashed: colour is never the only difference. **Rejected:** green and red lines only. | §3.3 | Proposed |
| F16 | The drop is decided at the piece, not at the finger. The carried piece is drawn above the finger at the size of the board, and `Landing` judges the cells that the piece itself covers: the nearest cell within one hexagon where it fits, or else the cell under the piece. The piece is let go where it is drawn. | The finger would cover a piece that is drawn under it, and a piece judged at the fingertip would land on a different cell from the one the player sees. **Rejected:** placing the piece where the finger touches the board. | §3.3 | Proposed |
| F17 | A refused move has no warning card. The refusal is shown where it happened (a dropped piece shakes and goes back to the tray, a refused swipe nudges the pieces, a refused tap shakes the selected piece), the phone buzzes, a screen reader announces the reason and `rejected` sounds once. When the move check already said no, the screen plays the sound and does not ask the game, so no event comes back. | A card over the board hides what the player was trying to do, and a refusal is not an error. **Rejected:** a message over the screen for every refused move, as `v1.0.0` did with a SnackBar. The warning card stays for other warnings. | §3.3 | Proposed |

## 7. Game rules the statement leaves open

| ID | Variant | Decision | § | Status |
| --- | --- | --- | --- | --- |
| R1 | Merge | Endless for now: no target tile and no victory. The game ends when no slide changes the board. Adding a target later is new code, not an edit of the engine: a rules class that wraps `MergeRules` (it is `final`), a factory that uses it, and one registration in `variants.dart` (see `docs/EXTENSIBILITY.md`). | §1.4, §5.1 | Decided (question Q3 to the professor) |
| R2 | Merge | A tile merges at most once per slide, resolved from the destination edge. | §1.4 | Proposed |
| R3 | Sort | When a stack holds 10 tiles of the same colour, those 10 tiles are removed and count as one goal. | §1.3 | Decided |
| R4 | Sort | Tiles move to the neighbouring stack with the most tiles of that colour on top; on a tie, to the first cell by (q, r). The cascade repeats until nothing changes. | §1.3 | Proposed |
| R5 | Fit | Placing, removing and turning a piece all count as moves (one move per 60-degree turn), and so do undo and redo. A placed piece must be removed before rotating it. Stars: one for finishing, one for few moves, one for speed; the thresholds are in each level's JSON. | §1.2 | Decided |
| R6 | Lines | Points = placed cells + cleared cells × 10 × multiplier. The multiplier is the number of lines in the turn, plus 1 for each consecutive previous turn with a line, up to +4. | §1.1 | Decided |

The exact formulas go in [`SCORING.md`](SCORING.md) (§5.1).

## 8. Design patterns

| Pattern | Category | Main classes | Problem it solves here |
| --- | --- | --- | --- |
| Abstract Factory | Creational | `GameVariantFactory` and one factory per variant; `IVariantModule` and one module per variant | Each variant needs a matching family of shape, pieces, rules and scoring; and, in layer 3, of serializer, mappers, animations and sounds |
| Builder | Creational | `FitLevelBuilder`, `SortLevelBuilder` (directed by the level readers) | Build a level from JSON step by step and validate it once, at the end |
| Adapter | Structural | `ViewModelNotifier` | Adapts our `IObservable` to Flutter's `ChangeNotifier` |
| Decorator | Structural | `LoggingDecorator`, `ErrorHandlingDecorator` (wired by `UseCaseAspects`); `BonusMultiplierScoring` | Add aspects without touching the use cases; a scoring variation without touching the scoring |
| Composite | Structural | `CompositeLevelSource` | Treat the app's and the server's levels as one source |
| Facade | Structural | `AudioFacade` | One simple audio interface over music, sound effects and mute |
| Null Object | Other | `OfflineServer` | An app without a server answers `offline` at once, and no use case notices |
| Strategy | Behavioural | `IGameRules`, `IScoringPolicy`, `IPieceSource`, `IStarRating`, `IProgressModel`, `ILevelUnlockPolicy`, `IStateSerializer`, cell, gesture, panel and turn animation mappers | Everything that varies between variants is an interchangeable class, with no `if` per variant |
| Template Method | Behavioural | `GameRulesTemplate.playTurn` | Fix the order of a turn and leave each variant only its steps |
| State | Behavioural | `GameSession` with `ISessionPhase` | Pause and finish without an `if` per phase |
| Observer | Behavioural | `GameEngine` with `IGameEventListener` | Sound reacts to the game without the engine knowing about it |
| Memento | Behavioural | `GameSession`, `GameSnapshot`, `MoveHistory` | Undo, redo and continue a game from snapshots |
| Iterator | Behavioural | `HexBoard` with `IHexIterator<T>` | Walk the board by axes, rings and neighbours without exposing its map |

Two things that look like patterns, and what we claim: the composition root (`AppComposition`) is built once and passed in, with no `getInstance()`, but nothing stops a second instance, so it is not a Singleton. `PerOwnerCommand` has the same port as the use case it forwards to and picks that use case by account when the command starts: a small wrapper, not a textbook Proxy or Decorator.

Not used: **Command** (GoF), because undo is solved by Memento and the moves are plain data (`ICommandService` is the command and handler style of the course material, not GoF Command); **Prototype**, because immutable state already creates new objects; **Visitor**, because each `PlayableVariant` creates its own view model.

Other patterns that appear: Repository, DTO, command/query handlers (CQS) and Composition Root.

## 9. Naming and notation

| ID | Decision | Status |
| --- | --- | --- |
| N1 | Class names say what the class does. The `I` prefix is only for interfaces, and a pattern suffix is allowed when it helps (`GameRulesTemplate`, `LoggingCommandDecorator`). | Decided |
| N2 | The class diagram follows the professor's whiteboard notation. Boxes show the kind (interface, abstract, enum), the name with its generics, attributes and methods, and, above a box, a yellow tag that names the design pattern the class plays (the table at the bottom of each sheet lists the tags). Relations are inheritance, implementation, «uses», and aggregation or composition with multiplicity. | Decided |
| N3 | The diagram writes `Promise<T>`, as in the course material; the Dart code uses `Future<T>`. | Decided |
| N4 | The class diagram's source is [`diagrams/src/class-model.mjs`](diagrams/src/class-model.mjs). The SVG, the PlantUML copy and the viewer are rebuilt from it (see [`diagrams/README.md`](diagrams/README.md)). | Decided |

## 10. Process

| ID | Decision | § | Status |
| --- | --- | --- | --- |
| P1 | Everything goes through a branch and a pull request. `main` is protected: one approval, resolved conversations, the `commitlint` check, linear history, and *rebase and merge* only. | §6.2, §8 | Decided |
| P2 | Conventional Commits, in English. | §6.2 | Decided |
| P3 | Every pull request with AI-assisted logic, architecture, structure or tests adds its entry to `AI_USAGE.md`. The prompt is a faithful paraphrase; "Modifications" and "Lessons" are written by the team. | §7.2 | Decided |
| P4 | The professor asked for tests above all on the backend, which keeps as much coverage as possible. The client has them too: every package has tests, CI fails a package without tests or below its coverage gate (`dart-packages.yml`), and every code change comes with its tests. This reverses the earlier "in the client, only packages that have a `test/` folder". | §3.6 | Decided |
| P5 | The game is offered as an APK in GitHub Releases, for an Android phone. The web build is not a delivery target: the release workflow also tries to publish it, but that step may fail without blocking the APK, and it has never run. | §8 | Decided |
| P6 | Project license: MIT (the `LICENSE` file). | §6.1 | Decided |
