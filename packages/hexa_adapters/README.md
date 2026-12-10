# hexa_adapters

Layer 3 (Interface Adapters) of HexaBlock Suite. It holds the **aspects** that wrap the generic use cases, the adapters that implement the ports of layer 2 (repositories, gateways, serializers, level sources), and the **presentation contracts** that the screens of layer 4 code against: view values, view models, the mappers of each variant and the variant catalog (`IVariantModule`).

## Rules

- **Only the inner layers and the libraries it adapts.** `pubspec.yaml` is the dependency rule of the layer: a package it does not declare cannot be imported (`depend_on_referenced_packages` is an error). It never imports the app's `lib/` (screens, widgets, composition root). **Pure Dart**, like layers 1 and 2: no Flutter and no plugin.
- **What needs Flutter or the device stays in layer 4.** The repositories are here, where the statement puts them, but they save through a small interface of this layer, `IKeyValueStore`; layer 4 implements it with `shared_preferences` or `flutter_secure_storage`. The source code dependency points inwards (Dependency Inversion), and the library can change without touching a repository. A pure Dart library needs no interface in between.
- **Failures in the type.** Every adapter answers `Result` or `Optional`. A library's exception is caught at the edge and becomes an `AppError`. No `?` in a public signature.
- **One adapter for the four variants.** Nothing here asks which variant it is serving. The variant-specific pieces (state serializers, cell, gesture and panel mappers, leaderboard submissions, the sounds of its events) are separate classes behind small interfaces, and `IVariantModule` is the one object that gathers them for a variant. A new variant is a new module (Open/Closed): its sounds, for example, come from its module's `sounds()`, which the composition root is meant to merge into the audio listener's table, so the audio code does not change. This package has the four state serializers and the interfaces; it has no module yet.

## Folders

| Folder | What it holds |
| --- | --- |
| `lib/src/audio/` | `ISoundPlayer` (the device's player), `AudioFacade` (sound effects and music, each muted on its own) and `AudioEventListener` (plays the sound of each game event) |
| `lib/src/catalog/` | `VariantDescriptor` (what the screens know about a variant, as data), `IPlayableVariant` and `IVariantModule` (everything particular to one variant, registered with one line) |
| `lib/src/levels/` | `ILevelSource`: where the levels of a game come from (an interface only, for now) |
| `lib/src/http/` | `ILeaderboardSubmission`: which results of a game go to its leaderboard (an interface only, for now) |
| `lib/src/presentation/` | What the screens of layer 4 code against: `IObservable` and `ObservableViewModel`, the view values (`views/`), the mappers from a variant's cells, gestures and tray to those values (`mappers/`), `IGameViewModel` and `GameUseCases` (`game/`), `PresentationErrors` |
| `lib/src/decorators/` | The aspects (AOP), `UseCaseAspects` that wires them, and the formatter of a game for the log |
| `lib/src/repositories/` | What is kept on the device: progress, settings, the saved game and the tokens |
| `lib/src/serializers/` | `IStateSerializer` and one serializer per variant, to save and restore a game |
| `lib/src/dtos/` | Progress, saved game, level and leaderboard result as simple values, ready to become JSON |
| `lib/src/storage/` | `IKeyValueStore`: where the repositories save, whatever the library is. `ISecureKeyValueStore`: one that encrypts, for the tokens |
| `lib/src/shared/` | `AdapterErrors`: the failures that only layer 3 can tell apart. `JsonMap` |

## Ports and who implements them

**Ports of layer 2 that this package implements:**

| Port (layer 2) | Implemented here by | Notes |
| --- | --- | --- |
| `IGameSessionRepository` | `LocalGameSessionRepository` | Saves through `IKeyValueStore`. `ListeningGameSessionRepository` wraps it and attaches the game event listeners once per game |
| `IProgressRepository` | `LocalProgressRepository` | `load`, `save`, `loadAll` and `delete` |
| `ISettingsRepository` | `LocalSettingsRepository` | |
| `IAuthTokenRepository` | `SecureAuthTokenRepository` | Asks for an `ISecureKeyValueStore` |
| `IAudioControl` | `AudioFacade` | Plays through `ISoundPlayer` |
| `IGameEventListener` (engine) | `AudioEventListener` | Looks up the sound by `GameEvent.name()` |

**Ports declared here:**

| Port (layer 3) | Implemented by | Where |
| --- | --- | --- |
| `IKeyValueStore` | the preferences of the device | Layer 4 |
| `ISecureKeyValueStore` | the keychain or keystore | Layer 4 |
| `ISoundPlayer` | an audio plugin | Layer 4 |
| `IStateSerializer<TState>` | `LinesStateSerializer`, `SortStateSerializer`, `FitStateSerializer`, `MergeStateSerializer` | Here |
| `IObservable` | `ObservableViewModel` | Here. Layer 4 adapts it to the framework's change notifier |
| `ILevelSource`, `ILeaderboardSubmission` | nothing yet | |
| `ICellViewMapper`, `IGestureToMoveMapper`, `IGamePanelMapper` | nothing yet | |
| `IVariantModule`, `IPlayableVariant`, `IGameViewModel` | nothing yet | |

**Ports of layer 2 with no implementation in this package yet:** `ILevelRepository`, `IGameFactoryProvider`, `IRemoteProgressGateway`, `ILeaderboardGateway` and `IAuthGateway`. `IClock` and `ILogger` are ports of layer 2 that layer 4 implements.

## Aspects (AOP)

AOP by design, as in chapter 10 of Seemann and van Deursen: every use case implements one of the two generic input ports of layer 2, `ICommandService<TCommand, TResponse>` or `IQueryService<TQuery, TResult>`, so each aspect is one Decorator that wraps any of them. No AOP library and no call to the logger inside a use case. Because the aspects wrap the generic use cases, they serve the four variants without touching any of them.

The client has the two aspects that do a real job on the device, with the same name and shape as in the backend:

| Aspect | What it does in the client | Use cases |
| --- | --- | --- |
| `LoggingDecorator<TIn, TOut>` | Logs what came in, what came out and how long it took. For the game commands, `ActiveGameLogFormatter` writes the board after the move, for any variant | Every use case |
| `ErrorHandlingDecorator<TIn, TOut>` | An unexpected exception of an adapter becomes `AdapterErrors.unexpected` and is logged, so the app shows a message instead of stopping. A failure to reach the server is retried after two seconds, only where repeating is safe | Every use case; retries only where the caller asks for them (see below) |

Both ports have the same `execute`, so one class implements the two. The wrapped use case comes in through `.command(inner)` or `.query(inner)`.

**`UseCaseAspects` is the one place that wraps a use case.** `UseCaseAspects(logger, clock).command(inner, networkRetries: n)` (or `.query`) returns the use case wrapped from the outside in: **Logging → ErrorHandling → use case**. The log then shows the final result, after any retry, and also the failure that error handling made out of an exception. It is meant for the composition root of layer 4, which does not exist yet: wrapping every use case there with it means no decorator is wired by hand.

**Retries are opt-in.** `networkRetries` is `0` by default. `ErrorHandlingDecorator` retries only when the answer is `AdapterErrors.networkUnavailable`, and only that many times; any other failure is returned at once. So a command that is not safe to repeat is never sent twice unless the caller asks. The intended use is `SyncProgress`, `SyncLeaderboard`, `GetLeaderboard` and `Login`; `RegisterUser` stays at `0`, because if the first request arrived, a second one would fail with "email already used".

Metrics, authentication and the leaderboard cache are aspects of the backend only:
- the duration that the logging aspect writes already covers the performance of the engine;
- a gateway without a token does not send anything, so a session check in the client would repeat that, and the real check is on the server;
- the leaderboard is expensive for the server, which caches it for every player.

## Storage

| Repository | Store it receives | Key | What cannot be read is… |
| --- | --- | --- | --- |
| `LocalProgressRepository` | Preferences | `progress.<game>` | a failure, so saving never replaces it with an empty progress. `delete(gameId)` does not read it, so it removes unreadable progress too: the way out used by the `ResetProgress` command. It resets this device only: the account is not changed, so for a logged-in player the next sync brings the account's progress back, and the saved game of that variant is kept |
| `LocalGameSessionRepository` | Preferences | `saved-game.<game>` | a failure: there is a game, but it cannot be continued. Starting a new one replaces it |
| `LocalSettingsRepository` | Preferences | `settings` | the default settings |
| `SecureAuthTokenRepository` | Keychain or Keystore | `auth-tokens` | not logged in |

- **The tokens can only go to the secure store.** `SecureAuthTokenRepository` asks for an `ISecureKeyValueStore`, which the preferences are not, so wiring it wrong in the composition root does not compile.
- **Writing fails as a value.** When the device cannot write, the store answers `AppError.storageUnavailable`, and what was saved before stays.
- **Continuing a game.** One generic `LocalGameSessionRepository` serves the four variants. It saves the snapshot (with the undos already used), the seed to go on, the played time and the level. To restore, it asks the variant's `IGameFactoryProvider` for the factory of that level, and the variant's `IStateSerializer` for the state. The same moves then give the same game as if the app had never been closed.

## Failures added by this layer

| `AdapterErrors` | Code | When |
| --- | --- | --- |
| `networkUnavailable` | `network-unavailable` | The server could not be reached. `ErrorHandlingDecorator` retries it where configured |
| `unexpected` | `unexpected` | An adapter threw an `Exception`. An `Error` is a programming error and is not caught |
| `unreadableData` | `unreadable-data` | What is saved on the device cannot be read, or is not what this version writes |

## Bounded type parameters

| Parameter | Bound | Why |
| --- | --- | --- |
| `TCell` of `ActiveGameLogFormatter` | `extends Object` | The engine's bound: a cell is a value or nothing (`Optional<TCell>`) |
| `TState` of `ActiveGameLogFormatter` | `extends IGameState<TCell>` | The formatter reads the board from the state |
| `TCell`, `TState` and `TPiece` of `LocalGameSessionRepository` | the same as `IGameSessionRepository` and `GameVariantFactory` | It only passes them along |
| `TCell` and `TState` of `ListeningGameSessionRepository` | the same as `IGameSessionRepository` | It only passes them along. `TMove` has none |
| `TIn`, `TOut` of `UseCaseAspects.command` and `.query` | none | The same as the decorators it builds |
| `TCell` of `BoardSerializer` | `extends Object` | The engine's bound |
| `TState` of `IStateSerializer` | none | It is only written and read as a whole |
| `TIn`, `TOut` of the decorators | none | They only pass them along. `TOut` may be `void` |
| `TCell` of `ICellViewMapper` and `BoardViewMapper` | `extends Object` | The engine's bound: they read cells from a `HexBoard<TCell>` |
| `TMove` of `IGestureToMoveMapper` | `extends Object` | `toMove` answers an `Optional<TMove>`, which never holds null |
| `TState` of `IGestureToMoveMapper` and `IGamePanelMapper` | none | The variant's mapper reads its own state; the generic code only passes it along |
| `TMove`, `TState` of `GameUseCases` | none | The same as the use cases it holds |
| `TCell`, `TState`, `TPiece` of `IVariantModule` | the same as `IGameFactoryProvider` | It hands out the variant's factory provider |
| `TMove` of `IVariantModule` | `extends Object` | It hands out an `IGestureToMoveMapper<TMove, TState>` |

## Adding a variant

A new variant is new classes, never an edit to the engine, the generic use cases or the aspects (Open/Closed). The rules, state, factory and progress model of the variant belong to layer 1 (`hexa_variants`). In this layer:

1. **State serializer.** Implement `IStateSerializer<TState>` (reuse `BoardSerializer` for the board), so a saved game of the variant can be continued.
2. **Mappers.** Implement `ICellViewMapper<TCell>`, `IGestureToMoveMapper<TMove, TState>` and `IGamePanelMapper<TState>`, so the generic game screen can draw the variant and play its moves.
3. **Leaderboard submission.** Implement `ILeaderboardSubmission`: which results of this game are sent, and with which fields.
4. **Sounds.** Choose a sound id for each event of the variant (`GameEvent.name()`).
5. **Module.** Gather the parts in an `IVariantModule` with its `VariantDescriptor` (the game id, whether it has levels, undo and redo, whether it is timed, the leaderboard unit and the most stars a level can give).
6. **Register it.** Add the module to the composition root of layer 4: one line. No use case, decorator or screen changes.
7. **Tests.** Round-trip the serializer, check that a continued game plays like one that was never closed, and test each mapper with the variant's own cells and gestures.
8. **Docs.** Update `docs/EXTENSIBILITY.md` and the tables in this file if a port or a bound changes.
