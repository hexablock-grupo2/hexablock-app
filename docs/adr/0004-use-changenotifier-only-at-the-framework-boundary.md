# ADR-0004: Use ChangeNotifier for view-model state, only at the framework boundary

- **Status:** Accepted
- **Date:** 2026-11-28 (amended 2026-12-10, accepted 2026-12-13)
- **Deciders:** MDiSc, manu-neg, marid29

## Context

The team chose `ChangeNotifier` (built into Flutter, no extra dependency) to tell the UI that a view model changed.

**Conflict with the dependency rule.** `ChangeNotifier` is declared in `package:flutter/foundation.dart`, part of the Flutter SDK (layer 4). The statement (§3.4, layer 3) puts view models in layer 3, Interface Adapters. If a view model extended `ChangeNotifier`, layer 3 would import layer 4, an outward dependency that §3.4 forbids. In practice:

- view models could not be tested with plain `dart test`, because `foundation.dart` needs the Flutter engine;
- changing the UI framework would force a rewrite of every view model;
- `hexa_adapters` could no longer be a pure Dart package (ADR-0002), and its architecture test would fail.

## Options considered

1. **View models extend `ChangeNotifier` directly**: the most common Flutter style and the least code. Con: it breaks the dependency rule, as explained above.
2. **Move view models to layer 4**: no violation on paper. Con: presentation logic moves to the framework layer, against §3.4, and becomes tied to Flutter.
3. **Use `Stream` (`dart:async`)**: pure Dart. Con: it is not the tool the team chose, and it brings subscription handling that `ChangeNotifier` avoids.
4. **Layer 3 declares its own observable interface; layer 4 adapts it to `ChangeNotifier`**: view models stay pure Dart, and widgets use `ListenableBuilder` as usual.

## Decision

Option 4.

- **Layer 3** (`packages/hexa_adapters`, `lib/src/presentation/observable_view_model.dart`): the interface `IObservable` (`addListener`, `removeListener`) and the pure Dart base class `ObservableViewModel`, which keeps the listeners, offers a protected `notifyListeners()` and a `dispose()`. `IGameViewModel` implements `IObservable`, because its state changes while an action runs (it is `busy` first, then shows the new board). It has no timer: the screen draws the stopwatch from `playedTime`, `capturedAt` and `timerRunning` of the state.
- **Layer 4:** `ViewModelNotifier extends ChangeNotifier`, which listens to an `IObservable`, calls `notifyListeners()` and stops listening in `dispose()`. Widgets only see the `ChangeNotifier`.
- This is the GoF **Adapter** pattern: an interface of ours adapted to the framework's interface.
- **Every call answers a `Result`.** View model methods return `Future<Result<T, AppError>>`, and the screen shows what each call returns. `Result` is in `hexa_common` and `AppError` is in `hexa_application` (layer 2). They are not game concepts, so they did not move into `hexa_engine`, and there is no copy of them in the presentation code.

## Consequences

- Easier: view models are tested with plain `dart test`, with no widgets. `ChangeNotifier` and `ListenableBuilder` are still used where they belong.
- Easier: in the defense, this is a concrete example of Dependency Inversion (layer 3 owns the interface, layer 4 implements it).
- Harder: a small amount of extra code (the base class and the bridge), each with its own tests. The bridge needs a widget test for `notifyListeners` and `dispose`.
- The view models are in layer 3: `GameViewModel` (behind `IGameViewModel`) and the ones for the home, level selection, result, settings, login and leaderboard screens, all extending `ObservableViewModel`. Layer 4 adapts them with `ViewModelNotifier` (`lib/frameworks/platform/view_model_notifier.dart`), and its screens watch that.

## AI assistance

Drafted with Claude Code and amended to match the `IObservable` + `ViewModelNotifier` Adapter implementation. Reviewed and accepted by the team (`AI_USAGE.md` Entries 001, 033, 037).
