# hexa_application

Layer 2 (Use Cases) of HexaBlock Suite: the generic use cases and the **ports** (interfaces) that layers 3 and 4 implement. One set of use cases serves the four variants.

## Rules

- **Pure Dart, and only the engine.** It depends on `hexa_engine`, `hexa_common` and `meta`. Never on `hexa_variants`, Flutter, `dart:io`, `http`, `shared_preferences` or anything in `lib/`. The libraries it imports are `package:hexa_engine`, `package:hexa_common` and `package:meta`.
- **It knows nothing of layers 3 and 4.** Storage, network, sound, time and logs are ports declared here and implemented outside (Dependency Inversion).
- **One engine, generic use cases.** A use case never names a variant and never asks which variant it is playing. Each variant gets its own instances of the same classes in the composition root, with its own factory provider and progress model.
- **Failures in the type.** Every use case answers `Future<Result<T, AppError>>`. A normal absence is an `Optional` (no saved game, no language chosen). Exceptions are kept for programming errors. No `?` in a public signature.
- **Values out, never the game.** Use cases do not return `GameSession` or `PlayerProgress`: their answers are immutable values (`ActiveGameResponse`, `LevelSlot`, …), so a screen cannot change the game behind the use cases' back.
- **The time comes from `IClock`.** The use cases ask it and pass the time to the domain as data, so a test can fix it.

## Folders

| Folder | What it holds |
| --- | --- |
| `lib/src/shared/` | `AppError`, the two input ports and the ports every feature uses (`IClock`, `ILogger`) |
| `lib/src/game/` | Playing a game: start, move, undo, redo, pause and the active game |
| `lib/src/progress/` | Progress, levels and leaderboards |
| `lib/src/account/` | Login, logout, registration and settings |

## Input ports

| Port | For | Answer |
| --- | --- | --- |
| `ICommandService<TCommand, TResponse>` | Use cases that change something | `Result<TResponse, AppError>` |
| `IQueryService<TQuery, TResult>` | Use cases that only read | `Result<TResult, AppError>` |

Every use case implements one of the two, so one decorator per cross-cutting concern (the client has logging and error handling, in `hexa_adapters`) wraps all of them: AOP without libraries. The game commands answer with the game as it is afterwards (`ActiveGameResponse`), because the move that ends a game also deletes the saved game, and the screen could not ask for it later. The other commands answer `void`. The active game is never cached: it changes with every move.

## Output ports

| Port | Kind | Implemented in |
| --- | --- | --- |
| `IGameSessionRepository<TCell, TMove, TState>` | Repository | Layer 3 |
| `IGameFactoryProvider<TCell, TMove, TState, TPiece>` | Abstract Factory provider | Layer 3 (`LevelGameFactoryProvider`, `EndlessGameFactoryProvider`) |
| `IProgressRepository` | Repository | Layer 3 |
| `ILevelRepository` | Repository | Layer 3 (`LevelRepository`) |
| `ISettingsRepository` | Repository | Layer 3 |
| `IAuthTokenRepository` | Repository | Layer 3 |
| `IRemoteProgressGateway` | Gateway | Layer 3 (an HTTP gateway, or `OfflineServer` when the app has no server) |
| `ILeaderboardGateway` | Gateway | Layer 3 (an HTTP gateway, or `OfflineServer` when the app has no server) |
| `IAuthGateway` | Gateway | Layer 3 (an HTTP gateway, or `OfflineServer` when the app has no server) |
| `IAudioControl` | Facade over the sound effects and the music, each with its own mute and volume, and the music track | Layer 3 (`AudioFacade`) |
| `IClock` | System clock | Layer 4 |
| `ILogger` | Log | Layer 4 |

The saved game keeps what restoring needs: the snapshot with its `undos`, the played time and `seedToContinue()`. A restored game starts paused. Only games in progress are saved.

## Commands, queries and responses

| Feature | Commands | Queries | Responses and data |
| --- | --- | --- | --- |
| Game | `StartGame`, `ApplyMove<TMove>`, `UndoMove`, `RedoMove`, `SetPaused` | `GetActiveGame`, `CheckMoves<TMove>` | `ActiveGameResponse<TState>` |
| Progress | `SyncProgress`, `SyncLeaderboard`, `ResetProgress` | `GetLevelSelection`, `GetLeaderboard` | `LevelRef`, `LevelSlot`, `LeaderboardEntry` |
| Account | `Login`, `Logout`, `RegisterUser`, `ChangeLanguage`, `SetSoundMuted`, `SetMusicMuted`, `SetSoundVolume`, `SetMusicVolume`, `ChooseMusic`, `ChooseTheme` | `GetAuthStatus`, `GetUserSettings` | `AuthTokens`, `UserSettings` |

`Login`, `RegisterUser` and `AuthTokens` do not override `toString`, so a password or a token never ends up in a log.

## Game use cases

| Use case | Command or query | What it does |
| --- | --- | --- |
| `StartGameUseCase` | `StartGame` | Asks the variant's factory provider for the level (or the endless game), starts a session seeded by the clock and saves it in place of the previous one |
| `ApplyMoveUseCase` | `ApplyMove<TMove>` | Plays the move and hands the game to `FinishedGameRecorder`. The answer carries the events of the turn (`ActiveGameResponse.events`), so the screen can show it; the answers of undo, redo, pause and a retried recording carry none. Sent again after a failed recording, it retries the recording |
| `UndoMoveUseCase` | `UndoMove` | Undoes the last move and saves the game. Undoing never ends a game |
| `RedoMoveUseCase` | `RedoMove` | Plays the undone move again and saves the game. Redoing never ends a game: a finished game cannot be undone, so the winning move never reaches the redo list |
| `SetPausedUseCase` | `SetPaused` | Pauses or resumes the game and saves it |
| `GetActiveGameUseCase` | `GetActiveGame` | The saved game, or empty. Never cached |
| `CheckMovesUseCase` | `CheckMoves<TMove>` | For a list of moves, whether the active game would accept each one, in the same order (`GameSession.check`, which runs only the first step of a turn). It plays nothing, saves nothing, sends no events and uses no random numbers. Fails with `no-active-game` without a game |

**`FinishedGameRecorder`** is the step after a move, not a use case, so no screen can call it on its own. A game that goes on is saved. A finished game has its result recorded in the progress first (with the variant's `IProgressModel`), and only then is the saved game deleted, so a failure in between never loses the result. If recording fails (the device cannot write), the finished game stays active in memory and the same `ApplyMove` retries the recording; recording a result twice changes nothing, because the progress keeps the best. If the app is closed instead, the saved game is the one before the last move.

A request the game refuses (a move against the rules, a paused or finished game, nothing to undo) changes nothing and fails with an `AppError` whose code is the engine's reason (`game-paused`, `nothing-to-undo`, …). Without a saved game, every game command fails with `no-active-game`. When the device cannot write (it may be full), every repository answers `AppError.storageUnavailable()` (`storage-unavailable`), so every screen can show the same warning and offer to retry.

## Progress, account and settings use cases

| Use case | Command or query | What it does |
| --- | --- | --- |
| `SyncProgressUseCase` | `SyncProgress` | Pulls the account's progress first, then reads the device's, so a result recorded while the pull was waiting for the network is kept. Merges them keeping the best of both, saves it on the device and then sends it. If the pull fails nothing is changed. Safe to repeat |
| `SyncLeaderboardUseCase` | `SyncLeaderboard` | Sends each game's progress to the leaderboards; the gateway chooses what each game sends (its score or its stars) and sends only what improved since it was last sent. Stops at the first failure; sending again is safe |
| `ResetProgressUseCase` | `ResetProgress` | Deletes the progress of one game on this device, without reading it, so it works when the saved progress is unreadable. The account and the saved game are not touched, so a sync brings the account's progress back. Safe to repeat, but not while a game is being saved or a sync is running |
| `GetLeaderboardUseCase` | `GetLeaderboard` | The best entries of a game, or of one of its levels |
| `GetLevelSelectionUseCase` | `GetLevelSelection` | Downloads new levels (best effort: offline, the saved ones are shown), then lists them in play order with the variant's unlock policy and what the player won in each |
| `LoginUseCase` | `Login` | Logs in and keeps the tokens on the device; nothing is saved if the login fails |
| `LogoutUseCase` | `Logout` | Deletes the tokens on this device. The server is not asked, so it works without a network; the progress on the device is not touched |
| `GetAuthStatusUseCase` | `GetAuthStatus` | Whether an account is logged in on this device, for the account screen. Reads only the device |
| `RegisterUserUseCase` | `RegisterUser` | Creates an account. Logging in is a separate step |
| `GetUserSettingsUseCase` | `GetUserSettings` | The saved settings, or the defaults: for the settings screen and for applying them when the app opens |
| `ChangeLanguageUseCase` | `ChangeLanguage` | Saves the language and keeps the other settings |
| `SetSoundMutedUseCase`, `SetMusicMutedUseCase` | `SetSoundMuted`, `SetMusicMuted` | Save the setting, then apply it to the sound effects or the music. If saving fails, the sound is left as it was |
| `SetSoundVolumeUseCase`, `SetMusicVolumeUseCase` | `SetSoundVolume`, `SetMusicVolume` | Save the volume (kept within 0 to 100), then apply it. If saving fails, the volume is left as it was |
| `ChooseMusicUseCase` | `ChooseMusic` | Saves the music track, then applies it. If saving fails, the music is left as it was |
| `ChooseThemeUseCase` | `ChooseTheme` | Saves the theme. Nothing else is told: the screens read it from the settings |

## Bounded type parameters

The game ports repeat the engine's bounds, because they pass the engine's own types:

| Parameter | Bound | Why |
| --- | --- | --- |
| `TCell` | `extends Object` | A board cell is a value or nothing (`Optional<TCell>`), never `null` |
| `TState` | `extends IGameState<TCell>` | The engine reads the board from every state |
| `TPiece` | `extends Object` | A piece source answers `Optional<TPiece>` |
| `TMove`, `TState` of `ActiveGameResponse`, `TCommand`, `TResponse`, `TQuery`, `TResult` | none | The use cases only pass them along |
