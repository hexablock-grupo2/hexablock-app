# ADR-0004: Use ChangeNotifier for view-model state, only at the framework boundary

- **Status:** Proposed
- **Date:** 2026-11-28
- **Deciders:** TODO(team)

## Context

The team chose `ChangeNotifier` (built into Flutter, no extra dependency) to notify the UI when a view model's state changes.

**Conflict with the dependency rule.** `ChangeNotifier` is declared in `package:flutter/foundation.dart`, which is part of the Flutter SDK (layer 4). The statement (§3.4, layer 3) and the v0 model put view models in **layer 3, Interface Adapters**. If `GameViewModel extends ChangeNotifier`, a layer 3 class imports layer 4. That is a dependency pointing **outwards**, which §3.4 forbids ("no inner layer knows anything about the outer layers"). In practice:

- View models could no longer be tested with plain `dart test`. They would need the Flutter test runner, because `foundation.dart` depends on the Flutter engine (`dart:ui`).
- Swapping the UI framework (§3.4, layer 4 "can be replaced without affecting the inner layers") would force a rewrite of every view model.
- The architecture test of ADR-0002 would fail on every view model.

## Options considered

1. **View models extend `ChangeNotifier` directly** — the most common Flutter style and the least code. Con: it breaks the dependency rule as explained above, and is hard to defend.
2. **Move view models to layer 4** — no violation on paper. Con: presentation logic moves into the framework layer, which contradicts §3.4 (view models belong to layer 3) and makes them framework-bound.
3. **Use `Stream`s (`dart:async`) instead** — pure Dart. Con: it is not the tool the team chose, and it brings subscription and lifecycle handling that `ChangeNotifier` avoids.
4. **Layer 3 declares its own observable port; layer 4 adapts it to `ChangeNotifier`** — view models stay pure Dart. A small bridge in layer 4 turns them into a `ChangeNotifier`/`Listenable`, so widgets use `ListenableBuilder` as usual.

## Decision

Option 4.

- **Layer 3** (`lib/adapters/presentation/`): `abstract interface class IObservableViewModel { void addListener(void Function() listener); void removeListener(void Function() listener); }`, plus a small pure Dart base class `ObservableViewModel` that keeps the listener list and exposes a protected `notify()`. View models (`GameViewModel`, `HomeViewModel`, …) extend it and expose an immutable state (`GameScreenState get state`).
- **Layer 4** (`lib/frameworks/presentation/`): `class ViewModelNotifier extends ChangeNotifier`, which subscribes to an `IObservableViewModel` and calls `notifyListeners()`. It also unsubscribes in `dispose()`. Widgets only see the `ChangeNotifier`.
- This is the GoF **Adapter** pattern: an internal interface adapted to the framework's interface. It justifies the pattern for the README instead of decorating it.

## Consequences

- Easier: view models are tested with plain `dart test`, with no widgets and no Flutter. `ChangeNotifier`, `ListenableBuilder` and Flutter's tooling are still used where they belong.
- Easier: in the defense, this is a concrete example of DIP (layer 3 owns the abstraction, layer 4 implements it) and of the dependency rule.
- Harder: about 30 extra lines (the base class and the bridge), each with its own tests. The bridge needs a widget test that checks `notifyListeners` and `dispose`.
- Open, resolved in plan step 3: v0's `IGameViewModel` methods return `Future<Result<GameScreenState, AppError>>`. With a `state` getter plus notifications, those methods could return `Future<Result<void, AppError>>`. Keeping both means two sources of truth, so the team should pick one.

## Update 2026-11-28: view models follow the v0 signatures

The team chose to follow the v0 class model exactly. Every view model now has the v0 signatures and returns `Result<T, AppError>` from each call (`HomeViewModel.games()/open()`, `IGameViewModel.start/continueGame/play/undo/redo/pause/resume`, `SettingsViewModel.changeLanguage/setMuted`, `LevelSelectViewModel.slots`, `ResultViewModel.summary/nextLevel/retry/newGame`, `LoginViewModel.login/register`, `LeaderboardViewModel.load`). Screens show the state each call returns.

The observable port and `ViewModelNotifier` are kept only for changes that no player action causes. Today that is only `IGameViewModel` (the game timer); no other view model notifies.

Where the v0 does not define something, the same style is used. Deviations from the v0, all forced by the current state of the project or by the screens of the statement:

| Deviation | Why |
| --- | --- |
| `GameId` / `LevelId` are `String` | The engine package that defines them does not exist yet |
| `Result` / `AppError` live in `lib/adapters/presentation/common/` | Same reason; they move to the shared kernel of `hexa_engine` |
| `IGameViewModel` has a `state` getter | The screen reads it when the timer notifies |
| `GameScreenState` keeps HUD, tray, message, capabilities and result besides the v0 fields | The statement mockups show them |
| `IPlayableVariant` adds `title()` and `preview()` | The home cards show the name and a small board |
| `SettingsViewModel` adds `setMusicMuted` and a `settings()` query; `changeLanguage` accepts null | Separate music switch, saved values on screen, and the "Automatic" language |
| `LeaderboardViewModel` adds `levels(gameId)` | The level filter needs the levels of the chosen game |
| `LoginViewModel` adds `signedInUser`; validation errors travel in `InvalidFormError extends AppError` | Greeting after sign-in; a message under each invalid field |
| No `restart()`; the pause menu restarts with `start(level)` | Same as the v0 |

Update 2026-12-02: Hexa Merge has no tray. The new tile appears by itself in a random empty cell (statement §1.4), so its tray is empty and the game screen hides the tray panel when there is nothing to place. This follows the statement text over its Merge mockup, which still shows a "new random tile" panel.

## AI assistance

Claude Code (Claude Opus 5.5) found the conflict and drafted the options. The team chose `ChangeNotifier` (2026-11-28) and decides how to reconcile it with the rule. AI_USAGE.md entry: pending.
