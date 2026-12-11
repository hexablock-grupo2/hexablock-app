# hexa_adapters

Layer 3 (Interface Adapters) of HexaBlock Suite. It holds the **aspects** that wrap the generic use cases, the adapters that implement the ports of layer 2 (repositories, gateways, serializers, level sources), and the **presentation contracts** that the screens of layer 4 code against: view values, view models, the mappers of each variant and the variant catalog (`IVariantModule`).

## Rules

- **Only the inner layers and the libraries it adapts.** `pubspec.yaml` is the dependency rule of the layer: a package it does not declare cannot be imported (`depend_on_referenced_packages` is an error). It never imports the app's `lib/` (screens, widgets, composition root). **Pure Dart**, like layers 1 and 2: no Flutter and no plugin.
- **What needs Flutter or the device stays in layer 4.** The repositories are here, where the statement puts them, but they save through a small interface of this layer, `IKeyValueStore`; layer 4 implements it with `shared_preferences` or `flutter_secure_storage`. The source code dependency points inwards (Dependency Inversion), and the library can change without touching a repository. The bundled level files are read the same way, through `IAssetReader`.
- **A pure Dart library is used directly.** `HexaApiClient` uses the `http` package with no interface in between: it receives an `http.Client` from outside, so a test passes a fake one, and `http` has no Flutter or device code.
- **Failures in the type.** Every adapter answers `Result` or `Optional`. A library's exception is caught at the edge and becomes an `AppError`. No `?` in a public signature.
- **One adapter for the four variants.** Nothing here asks which variant it is serving. The variant-specific pieces (state serializers, cell, gesture and panel mappers, turn animations, idle hints, leaderboard submissions, the sounds of its events) are separate classes behind small interfaces, and `IVariantModule` is the one object that gathers them for a variant. Each variant has its module, `HexaLinesModule`, `HexaSortModule`, `HexaFitModule` and `HexaMergeModule`, in `lib/src/variants/<variant>/` next to its mappers. A new variant is a new module (Open/Closed): its sounds, for example, come from its module's `sounds()`, which the composition root gives to the audio listener of its games, so the audio code does not change.

## Folders

| Folder | What it holds |
| --- | --- |
| `lib/src/audio/` | `ISoundPlayer` (the device's player), `AudioFacade` (sound effects and music, each with its own mute and volume, and the music track) and `AudioEventListener` (plays the sound of the events that have a row in its table; the sounds inside a turn are cues of the animation) |
| `lib/src/catalog/` | `VariantDescriptor` (what the screens know about a variant, as data), `IVariantModule` (everything particular to one variant; one line in layer 4 registers it), `IPlayableVariant` with its one implementation `PlayableVariant`, and `VariantCatalog` (the variants the app offers) |
| `lib/src/variants/<variant>/` | One folder per variant: its module, its cell, gesture and panel mappers, its turn animations and its idle hint (and the Hexa Fit tray). `shared/` has what several variants use: the sounds every variant has, the steps of a chain (`turn_steps.dart`) and the shape drawn for a piece |
| `lib/src/levels/` | `ILevelSource` and its sources (the bundled files, the server with a copy on the device, and both joined), `LevelRepository`, the level readers (one per game with levels) and the two factory providers |
| `lib/src/http/` | `HexaApiClient` (the one place that talks HTTP, with token refresh), the three gateways, `ILeaderboardSubmission` with its three strategies, the ledger of what was already sent, `ApiLimits` (the ranges the API accepts) and `accountIdOf` (the account id inside an access token) |
| `lib/src/offline/` | `OfflineServer`: the stand-in for the server when the app has no API address |
| `lib/src/presentation/` | What the screens of layer 4 code against: `IObservable` and `ObservableViewModel`, the view values (`views/`, including `TurnAnimation`, `IdleHint` and `AllowedGestures`, which are plain data), the mappers from a variant's cells, gestures, tray, turn events and state to those values (`mappers/`), `IGameViewModel`, `GameViewModel`, `GameUseCases` and `GestureCheck` (`game/`), the view models of the home, level selection, result, settings, login and leaderboard screens, and `PresentationErrors` |
| `lib/src/decorators/` | The aspects (AOP), `UseCaseAspects` that wires them, the formatter of a game for the log, and `PerOwnerCommand` (runs a command for the account that owns the progress) |
| `lib/src/repositories/` | What is kept on the device: progress, settings, the saved game and the tokens. `OwnerAuthTokenRepository` is the login's view of the tokens |
| `lib/src/serializers/` | `IStateSerializer` and one serializer per variant, to save and restore a game |
| `lib/src/dtos/` | Progress, saved game, level, leaderboard entry and leaderboard result as simple values, ready to become JSON |
| `lib/src/storage/` | `IKeyValueStore`: where the repositories save, whatever the library is. `ISecureKeyValueStore`: one that encrypts, for the tokens. `ProgressOwner` and `ProgressOwners`: whose progress is on the device. `OwnedKeyValueStore`: the part of the device of one owner |
| `lib/src/shared/` | `AdapterErrors`: the failures that only layer 3 can tell apart. `JsonMap` |

## Ports and who implements them

**Ports of layer 2 that this package implements:**

| Port (layer 2) | Implemented here by | Notes |
| --- | --- | --- |
| `IGameSessionRepository` | `LocalGameSessionRepository` | Saves through `IKeyValueStore`. `ListeningGameSessionRepository` wraps it and attaches the game event listeners once per game |
| `IProgressRepository` | `LocalProgressRepository` | `load`, `save`, `loadAll` and `delete`. The composition root gives it an `OwnedKeyValueStore`, so each account has its own progress (see "Accounts on one device") |
| `ISettingsRepository` | `LocalSettingsRepository` | |
| `IAuthTokenRepository` | `SecureAuthTokenRepository`, `OwnerAuthTokenRepository` | The first asks for an `ISecureKeyValueStore`. It also implements `IAuthTokenSource`, which `HexaApiClient` uses to read and replace the tokens. The second wraps the first for the login (Decorator): saving the tokens of an account also makes it the owner of the progress |
| `ICommandService` (decorator) | `PerOwnerCommand` | Runs a command with the use case of the account that owns the progress when it starts (see "Accounts on one device") |
| `ILevelRepository` | `LevelRepository` | Lists the levels of a source in play order; the level's data is read when the game starts |
| `IGameFactoryProvider` | `LevelGameFactoryProvider`, `EndlessGameFactoryProvider` | The first finds a level in the source, reads it and builds the factory; the second gives the one factory of a game without levels |
| `IRemoteProgressGateway` | `HttpProgressGateway`, `OfflineServer` | |
| `ILeaderboardGateway` | `HttpLeaderboardGateway`, `OfflineServer` | |
| `IAuthGateway` | `HttpAuthGateway`, `OfflineServer` | |
| `IAudioControl` | `AudioFacade` | Plays through `ISoundPlayer`; applies the mutes, the two volumes and the music track |
| `IGameEventListener` (engine) | `AudioEventListener` | Looks up the sound by `GameEvent.name()`. The table of the app holds only what is heard at once (the refused move); each module gives its own rows with `sounds()` |

**Ports declared here:**

| Port (layer 3) | Implemented by | Where |
| --- | --- | --- |
| `IKeyValueStore` | the preferences of the device | Layer 4 |
| `IKeyValueStore` (second implementation) | `OwnedKeyValueStore` | Here. It wraps another store and puts the owner's prefix in front of every key (Decorator) |
| `ISecureKeyValueStore` | the keychain or keystore | Layer 4 |
| `ISoundPlayer` | an audio plugin (the music through `SeamlessMusic`) | Layer 4 |
| `IAssetReader` | the app's asset bundle | Layer 4 |
| `IStateSerializer<TState>` | `LinesStateSerializer`, `SortStateSerializer`, `FitStateSerializer`, `MergeStateSerializer` | Here |
| `ILevelSource` | `AssetLevelSource`, `CachedRemoteLevelSource`, `CompositeLevelSource` | Here |
| `ILevelReader<TLevel>` | `SortLevelReader`, `FitLevelReader` | Here |
| `ILeaderboardSubmission` | `EndlessScoreSubmission`, `LevelScoreSubmission`, `LevelStarsSubmission` | Here |
| `IAuthTokenSource` | `SecureAuthTokenRepository` | Here |
| `ICellViewMapper`, `IGestureToMoveMapper`, `IGamePanelMapper` | four implementations of each, one per variant (for example `SortCellViewMapper`, `FitGestureMapper`, `MergePanelMapper`) | Here |
| `ITurnAnimationMapper<TState>` | `LinesTurnAnimations`, `FitTurnAnimations`, `SortTurnAnimations`, `MergeTurnAnimations`, and `NoTurnAnimations` for a game that does not animate | Here |
| `IIdleHintMapper<TState>` | `LinesIdleHint`, `FitIdleHint`, `SortIdleHint`, `MergeIdleHint`, and `NoIdleHint` | Here |
| `IVariantModule` | `HexaLinesModule`, `HexaSortModule`, `HexaFitModule`, `HexaMergeModule` | Here |
| `IPlayableVariant` | `PlayableVariant` | Here |
| `IGameViewModel` | `GameViewModel` | Here |
| `IObservable` | `ObservableViewModel` | Here. Layer 4 adapts it to the framework's change notifier |

`IClock` and `ILogger` are ports of layer 2 that layer 4 implements.

## Levels

- **Where levels come from.** `ILevelSource` answers the levels of a game as `LevelDto` values (an id, the game, the order, a schema version and a `section` with the game's own data) and can refresh itself.
  - `AssetLevelSource`: the JSON files bundled with the app, one file per level. A file that is not valid, or that belongs to another game, fails the whole list: a mistake in a bundled file must be seen.
  - `CachedRemoteLevelSource`: the server's levels, kept on the device. `refresh` asks the server and saves the answer; `levelsOf` only reads what was saved, so the game never waits for the network to list its levels. The `ETag` of the server is saved with the levels and sent back, so an unchanged list costs a `304`. A refresh waits 3 seconds at most. A refresh that fails changes nothing, and levels written in a schema version this app does not read are left out. When one is left out, the `ETag` is not saved either, so an updated app asks again and gets the level instead of a `304`.
  - `CompositeLevelSource`: joins several sources. A level that is in more than one is taken from the last, so the sources are given from the least to the most trusted (the bundled ones first, the server's last). If one source fails, the others still answer: an unreachable server does not hide the bundled levels.
- **Readers.** `ILevelReader<TLevel>` turns the `section` of a `LevelDto` into the level of one game (Strategy). `SortLevelReader` and `FitLevelReader` read the data and leave the checks to `SortLevelBuilder` and `FitLevelBuilder` of layer 1. Hexa Sort also limits the board radius, so a bad file from the server cannot build a giant board.
- **Starting a game.** `LevelGameFactoryProvider` finds the level in the source, reads it and builds the variant's factory. It is the same class for every game with levels; only the reader and the build function change.

## Server

- **`HexaApiClient`** is the only class that sees HTTP. It builds the request, sends it and answers a `Result`: the gateways never see a status code, an exception or a token. A failed status becomes an `AppError` with the server's own code (or `http-<status>`), and any failure to get an answer becomes `network-unavailable`. A request that needs the account carries the access token. When the server answers 401, the client asks once for a new pair of tokens, saves it and sends the request again; requests that fail at the same time share that single refresh. If the refresh token is refused too, the tokens are deleted and the answer is `unauthenticated`. Tokens never reach a log or an error. A request can name the account whose data it carries (`ApiRequest.account`); the client never sends it with the tokens of another account, not even after a refresh, and answers `unauthenticated`. It reads the account from the access token with `accountIdOf`, which does not check the signature (that is the server's job; here the id only chooses where to save).
- **Gateways.** `HttpAuthGateway` (login and register), `HttpProgressGateway` (pull and push the progress) and `HttpLeaderboardGateway` (read a leaderboard and send results) implement the three gateway ports of layer 2 over the client. A push only writes values inside the limits the API accepts (`ApiLimits`), because the server refuses the whole push if one entry is wrong.
- **A gateway serves one owner.** `HttpProgressGateway` and the sending side of `HttpLeaderboardGateway` (`submit`) are built for a `ProgressOwner`. If another account is logged in, or nobody is, they send nothing and answer `unauthenticated`. Reading a leaderboard (`top`) is public and serves anyone.
- **Progress is sent in parts when the server refuses it.** If the server refuses a push (`validation-failed` or `unknown-game`), the games are sent one by one, and then the levels of a refused game one by one, so only what is really refused is left out. Sending in parts is safe because the server keeps the best of what it has and what it gets. If nothing was accepted, the push fails with the refusal; any other failure stops at once.
- **Which results each game sends** is an `ILeaderboardSubmission` (Strategy), because each game's leaderboard accepts different fields:

  | Strategy | Used by | What it sends |
  | --- | --- | --- |
  | `EndlessScoreSubmission` | Hexa Lines, Hexa Merge | The best score, as a finished game with no level |
  | `LevelScoreSubmission` | Hexa Sort | The best score of each completed level, as a victory |
  | `LevelStarsSubmission` | Hexa Fit | The stars of each completed level, as a victory, and never a score: the API refuses any number there |

- **Sent only once.** The API keeps every result it receives, so `HttpLeaderboardGateway` remembers in `SentResultsLedger` the best value sent for each game and level, and sends a result only when it beats that value. A result is recorded only after the server accepted it, so a failed send is tried again by the next sync. A result the server refuses for its content (it would be refused again) is skipped and the others still go. Any other failure (no connection, no session, a server error) stops and is answered. Calls to `submit` that overlap run one after the other, so a result is not sent twice, and scores and stars are brought inside the API's range before they are sent.
- **No server.** `OfflineServer` (Null Object) implements the three gateway ports and answers `offline` to every call at once, without waiting. The composition root can pick it when the app is built without an API address, and no use case notices.

## View models

The screens of layer 4 code against these, which are pure Dart and tested without widgets. All of them extend `ObservableViewModel`; each call answers a `Result`.

| View model | Screen | What it does |
| --- | --- | --- |
| `GameViewModel` (behind `IGameViewModel`) | The game screen, the same for every variant | Starts, continues, plays gestures, undoes, redoes, pauses. One action runs at a time. It knows no variant: the mappers and the use cases come in from the module. After a move it gives the events of the turn to the game's `ITurnAnimationMapper` and keeps the `TurnAnimation` in the state. After each action it asks `GestureCheck` which gestures the game would accept (the `CheckMoves` query) and keeps the answer in `GameScreenState.allowed`; `idleHint()` reads it through the game's `IIdleHintMapper` |
| `HomeViewModel` | Home | One card per variant of the catalog, with its saved game, then a best-effort sync of progress and leaderboard |
| `LevelSelectViewModel` | Level selection | The levels of a game with what the player won in each. An answer that arrives after a newer request is ignored |
| `ResultViewModel` | Result | Finds the next level, plays it or retries, and, when given a publisher, sends the result to the leaderboards (best effort) |
| `SettingsViewModel` | Settings | Language, the two mute switches, the two volumes, the music track, the theme and the reset of one game's progress on this device. The switches and the volumes move at once and their commands wait in a queue (`SerialQueue`), so the last one wins; if a command fails, the control goes back to what is saved |
| `LoginViewModel` | Account | Asks whether an account is logged in. If not, checks the form, calls the use case, and merges the progress after logging in. If so, offers logging out. It does not know which account: the screen only says that one is signed in |
| `LeaderboardViewModel` | Leaderboard | The best entries of a game or level, in the unit of the variant (points or stars) |

## Aspects (AOP)

AOP by design, as in chapter 10 of Seemann and van Deursen: every use case implements one of the two generic input ports of layer 2, `ICommandService<TCommand, TResponse>` or `IQueryService<TQuery, TResult>`, so each aspect is one Decorator that wraps any of them. No AOP library and no call to the logger inside a use case. Because the aspects wrap the generic use cases, they serve the four variants without touching any of them.

The client has the two aspects that do a real job on the device, with the same name and shape as in the backend:

| Aspect | What it does in the client | Use cases |
| --- | --- | --- |
| `LoggingDecorator<TIn, TOut>` | Logs what came in, what came out and how long it took. For the game commands, `ActiveGameLogFormatter` writes the board after the move, for any variant | Every use case |
| `ErrorHandlingDecorator<TIn, TOut>` | An unexpected exception of an adapter becomes `AdapterErrors.unexpected` and is logged, so the app shows a message instead of stopping. A failure to reach the server is retried after two seconds, only where repeating is safe | Every use case; retries only where the caller asks for them (see below) |

Both ports have the same `execute`, so one class implements the two. The wrapped use case comes in through `.command(inner)` or `.query(inner)`.

**`UseCaseAspects` is the one place that wraps a use case.** `UseCaseAspects(logger, clock).command(inner, networkRetries: n)` (or `.query`) returns the use case wrapped from the outside in: **Logging → ErrorHandling → use case**. The log then shows the final result, after any retry, and also the failure that error handling made out of an exception. The composition root of layer 4 (`lib/frameworks/di/`) wraps every use case with it, so no decorator is wired by hand.

**Retries are opt-in.** `networkRetries` is `0` by default. `ErrorHandlingDecorator` retries only when the answer is `AdapterErrors.networkUnavailable`, and only that many times; any other failure is returned at once. So a command that is not safe to repeat is never sent twice unless the caller asks. The intended use is `SyncProgress`, `SyncLeaderboard`, `GetLeaderboard` and `Login`; `RegisterUser` stays at `0`, because if the first request arrived, a second one would fail with "email already used". `offline` is not retried: repeating cannot change it.

Metrics, authentication and the leaderboard cache are aspects of the backend only:
- the duration that the logging aspect writes already covers the performance of the engine;
- the session lives in `HexaApiClient`, not in a decorator, because refreshing the token needs the HTTP exchange. A request that needs the account is not sent when there is no token (the client answers `unauthenticated`), so a session check in the client would repeat that, and the real check is on the server;
- the leaderboard is expensive for the server, which caches it for every player.

## Storage

| Store user | Store it receives | Key | What cannot be read is… |
| --- | --- | --- | --- |
| `LocalProgressRepository` | `OwnedKeyValueStore` over the preferences | `progress.<game>` (`account.<id>.progress.<game>` for an account that is not the first) | a failure, so saving never replaces it with an empty progress. `delete(gameId)` does not read it, so it removes unreadable progress too: the way out used by the `ResetProgress` command. It resets the current account on this device only: the other accounts are not touched, the server is not changed (so for a logged-in player the next sync brings the account's progress back), the ledger of sent results is kept, and the saved game of that variant is kept |
| `LocalGameSessionRepository` | Preferences | `saved-game.<game>` | a failure: there is a game, but it cannot be continued. Starting a new one replaces it |
| `LocalSettingsRepository` | Preferences | `settings` | the default settings |
| `SecureAuthTokenRepository` | Keychain or Keystore | `auth-tokens` | not logged in |
| `ProgressOwners` | Preferences (without prefix) | `progress-owner` | a failure, never the guest: it could give the progress of one player to another |
| `SentResultsLedger` (inside `HttpLeaderboardGateway`) | `OwnedKeyValueStore` over the preferences | `submitted.<game>` (`account.<id>.submitted.<game>` for an account that is not the first) | an empty ledger: the results are sent again, which is safe because a leaderboard keeps each player's best, while losing a result is not |
| `CachedRemoteLevelSource` | Preferences | `levels.<game>` and `levels-etag.<game>` | no saved levels (an empty list, so the bundled ones still show). The `ETag` is sent only when the saved levels can be read, and the next refresh replaces the damaged copy |

- **The tokens can only go to the secure store.** `SecureAuthTokenRepository` asks for an `ISecureKeyValueStore`, which the preferences are not, so wiring it wrong in the composition root does not compile.
- **Changes to the tokens run one after another.** `SecureAuthTokenRepository` puts `store`, `clear`, `replaceIf` and `clearIf` in a queue. `HexaApiClient` renews or deletes tokens only with `replaceIf` and `clearIf`, which check that the saved tokens are still the ones it used. So a logout or a login that happens while a refresh is on its way is never undone by the old session's answer.
- **Writing fails as a value.** When the device cannot write, the store answers `AppError.storageUnavailable`, and what was saved before stays.
- **Continuing a game.** One generic `LocalGameSessionRepository` serves the four variants. It saves the snapshot (with the undos already used), the seed to go on, the played time and the level. To restore, it asks the variant's `IGameFactoryProvider` for the factory of that level, and the variant's `IStateSerializer` for the state. The same moves then give the same game as if the app had never been closed.

## Accounts on one device

The progress belongs to an account, not to the phone: a second account that logs in on the same device must not get the progress and the sent results of the first.

| Class | What it does |
| --- | --- |
| `ProgressOwner` | Whose progress it is: an account (`ProgressOwner.account`) or the guest (`ProgressOwner.guest`), who is nobody who has ever logged in. It gives the `keyPrefix` of its keys. It does not override `toString`, so an account id never reaches a log |
| `ProgressOwners` | Keeps the owner on the device, under `progress-owner`, as the current account and the first account that ever logged in. `current()` reads it and `changeTo(id)` writes it |
| `OwnedKeyValueStore` | An `IKeyValueStore` (Decorator) that puts the owner's prefix in front of every key. `ofCurrent` uses whoever owns the progress at each call; `of` keeps one owner, even after another account logs in. A repository that uses it knows nothing about accounts |
| `OwnerAuthTokenRepository` | The login's `IAuthTokenRepository` (Decorator over the token repository). `store` saves the tokens first and then makes their account the owner; it fails with `invalid-response`, saving nothing, if the token does not say which account it is. `isAuthenticated` is true only if the tokens belong to the owner. Only the login uses it: `HexaApiClient` keeps the plain repository, because renewing a session never changes the owner |
| `PerOwnerCommand<TIn, TOut>` | Runs a command with the use case of the owner when the command starts. It builds one use case per owner, over that owner's part of the device and that owner's gateways. If another account logs in while the command runs, the command goes on with the owner it started with. It is meant for `SyncProgress` and `SyncLeaderboard` |

Which keys each owner uses:

| Owner | Key prefix | Example |
| --- | --- | --- |
| Guest (nobody has ever logged in) | none | `progress.<game>` |
| First account that logged in | none, the same keys as the guest | `progress.<game>` |
| Any other account | `account.<id>.` | `account.<id>.progress.<game>` |

The same prefix goes in front of `submitted.<game>`. The record `progress-owner` is never prefixed.

How it works:

- **The first account inherits the guest's progress.** Nothing is copied: the record only says that the keys without prefix are now that account's, which is one write, so it cannot be left half done or happen twice.
- **Only a login changes the owner.** After a logout (the Log out button of the account screen, which only deletes the tokens), or when the session expires, the last account is still the owner: its progress stays visible and the player can go on offline. What is played while logged out counts for that last account, and the next login of the same account sends it. The server is not asked and the next login of another account does not delete anything.
- **Data from an older build.** If the device has tokens or progress but no `progress-owner` record, the owner is the guest: the progress is shown, but the tokens belong to an account that is not the owner, so nothing is sent and the player has to log in again. That login makes the account the first one, and it inherits the progress.
- **A damaged record.** If `progress-owner` cannot be read as a record, everything that asks for the owner fails (the progress screens, reset and sync), so the progress of one player is never given to another. The next login repairs it: it writes a record with no first account (`first` is empty, which is never an id), so every account, the one that logs in included, uses its own prefix and nobody inherits the keys without prefix. If the device cannot read at all, the login fails and nothing is overwritten.
- **Tokens and owner can disagree for a moment.** A login saves the tokens first and the owner second. In between (or if the app dies there) they disagree, `HexaApiClient` sends nothing, and the player has to log in again.
- **Reset.** `ResetProgress` deletes the progress of one game of the current account only, and keeps the ledger of sent results: the leaderboard still has them, and the next sync would only send them again.
- **Not per account.** The saved game, the settings and the levels are not under an owner: a game left half played belongs to the phone.

The wiring is in the composition root of layer 4: `lib/frameworks/di/app_composition.dart`, `app_storage.dart` and `variant_wiring.dart`. `test/support/fake_phone.dart` shows it without Flutter.

## Failures added by this layer

| `AdapterErrors` | Code | When |
| --- | --- | --- |
| `networkUnavailable` | `network-unavailable` | The server could not be reached. `ErrorHandlingDecorator` retries it where configured |
| `offline` | `offline` | The app has no server (built without an API address). Answered at once by `OfflineServer`, never retried |
| `invalidResponse` | `invalid-response` | The server answered, but with data the app cannot read. Not retried |
| `invalidRequest` | `invalid-request` | The route cannot be written as a URL (a part such as `..`), so nothing was sent. A mistake in the app |
| `unauthenticated` | `unauthenticated` | The request needs an account and there is no valid session: nobody is logged in, or the refresh token was refused |
| `unexpected` | `unexpected` | An adapter threw an `Exception`. An `Error` is a programming error and is not caught |
| `unreadableData` | `unreadable-data` | What is saved on the device cannot be read, or is not what this version writes |
| `levelNotFound` | `level-not-found` | There is no level with that id. An endless game gives it too when asked for a level |
| `invalidLevel(message)` | `invalid-level` | A level file or a server answer is not a valid level. The message says what is wrong, for the log |
| `levelRequired` | `level-required` | A game with levels was asked to start without choosing a level |

The view models add their own in `PresentationErrors`: `busy`, `gesture-ignored`, `invalid-form`, `unsupported-language`, `unknown-game` and `no-next-level`.

## Bounded type parameters

| Parameter | Bound | Why |
| --- | --- | --- |
| `TCell` of `ActiveGameLogFormatter` | `extends Object` | The engine's bound: a cell is a value or nothing (`Optional<TCell>`) |
| `TState` of `ActiveGameLogFormatter` | `extends IGameState<TCell>` | The formatter reads the board from the state |
| `TCell`, `TState` and `TPiece` of `LocalGameSessionRepository` | the same as `IGameSessionRepository` and `GameVariantFactory` | It only passes them along |
| `TCell` and `TState` of `ListeningGameSessionRepository` | the same as `IGameSessionRepository` | It only passes them along. `TMove` has none |
| `TCell`, `TState` and `TPiece` of `LevelGameFactoryProvider` and `EndlessGameFactoryProvider` | the same as `IGameFactoryProvider`: `TCell` and `TPiece` extend `Object`, `TState` extends `IGameState<TCell>` | They build and hand out a `GameVariantFactory`, which requires those bounds |
| `TMove` of `LevelGameFactoryProvider`, `EndlessGameFactoryProvider` and `IGameFactoryProvider` | none | The factory only passes the move type along |
| `TLevel` of `ILevelReader` and `LevelGameFactoryProvider` | `extends Object` | A level read from a file is never null: a bad file is an `InvalidLevel`, not a null |
| `TIn`, `TOut` of `UseCaseAspects.command` and `.query` | none | The same as the decorators it builds |
| `TCell` of `BoardSerializer` | `extends Object` | The engine's bound |
| `TState` of `IStateSerializer` | none | It is only written and read as a whole |
| `TIn`, `TOut` of the decorators and of `PerOwnerCommand` | none | They only pass them along. `TOut` may be `void` |
| `TCell` of `ICellViewMapper` and `BoardViewMapper` | `extends Object` | The engine's bound: they read cells from a `HexBoard<TCell>` |
| `TMove` of `IGestureToMoveMapper` | `extends Object` | `toMove` answers an `Optional<TMove>`, which never holds null |
| `TState` of `IGestureToMoveMapper`, `IGamePanelMapper`, `ITurnAnimationMapper` and `IIdleHintMapper` | none | The variant's mapper reads its own state; the generic code only passes it along |
| `TMove` of `GestureCheck` | `extends Object` | It asks the gesture mapper for an `Optional<TMove>` and sends the moves as a `CheckMoves<TMove>` query |
| `TMove`, `TState` of `GameUseCases` | none | The same as the use cases it holds |
| `TCell`, `TMove` of `GameViewModel` and `PlayableVariant` | `extends Object` | They match the mappers they use, which have those bounds |
| `TState` of `GameViewModel` and `PlayableVariant` | `extends IGameState<TCell>` | The view model draws the board of any state, and reads it from `IGameState` |
| `TCell`, `TState`, `TPiece` of `IVariantModule` | the same as `IGameFactoryProvider` | It hands out the variant's factory provider |
| `TMove` of `IVariantModule` | `extends Object` | It hands out an `IGestureToMoveMapper<TMove, TState>` |
## Adding a variant

A new variant is new classes, never an edit to the engine, the generic use cases or the aspects (Open/Closed). The rules, state, factory and progress model of the variant belong to layer 1 (`hexa_variants`). In this layer:

1. **State serializer.** Implement `IStateSerializer<TState>` (reuse `BoardSerializer` for the board), so a saved game of the variant can be continued.
2. **Mappers.** Implement `ICellViewMapper<TCell>`, `IGestureToMoveMapper<TMove, TState>` and `IGamePanelMapper<TState>`, so the generic game screen can draw the variant and play its moves. Also implement `ITurnAnimationMapper<TState>` (how a turn is shown: it turns the state before, the events and the state after into a `TurnAnimation`) and `IIdleHintMapper<TState>` (what to suggest to a player who is stuck, read from the gestures the game allows), or answer `NoTurnAnimations` and `NoIdleHint`.
3. **Levels.** If the variant has levels, implement an `ILevelReader<TLevel>` for its section and build its provider with `LevelGameFactoryProvider`. If not, use `EndlessGameFactoryProvider`.
4. **Leaderboard submission.** Reuse one of the three strategies, or implement `ILeaderboardSubmission`: which results of this game are sent, and with which fields.
5. **Sounds.** A sound is either a row of the module's `sounds()` (event name to sound id, next to the sounds every variant has) or a cue of the variant's animation, never both for the same event; a test checks it.
6. **Module.** Gather the parts (`cells()`, `gestures()`, `panel()`, `animations()`, `hints()`, `serializer()`, `submission()`, `sounds()`, `factories()`) in an `IVariantModule` with its `VariantDescriptor` (the game id, whether it has levels, undo and redo, whether it is timed, the leaderboard unit and the most stars a level can give).
7. **Register it.** In layer 4, add the module to `lib/frameworks/di/variants.dart`: one line registers it. No use case, decorator or screen changes. The rest is this list:
   - the title and the hint of the game in both ARB files (`lib/frameworks/l10n/arb/`), and two lines for them in `lib/frameworks/l10n/keyed_texts.dart`. A new HUD or tray key needs the same;
   - if it has levels, their folder in the assets of `pubspec.yaml`;
   - the sound files under `assets/audio/sfx/`, if they are new.
8. **Tests.** Round-trip the serializer, check that a continued game plays like one that was never closed, and test each mapper with the variant's own cells and gestures.
9. **Docs.** Update `docs/EXTENSIBILITY.md` and the tables in this file if a port or a bound changes.
