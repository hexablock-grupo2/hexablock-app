# ADR-0002: Map the Clean Architecture layers to packages and folders

- **Status:** Proposed
- **Date:** 2026-11-28 (amended 2026-12-10)
- **Deciders:** TODO(team)

## Context

§3.4 requires four concentric layers with dependencies pointing inwards only, and §4.2 requires a diagram that places every component in a layer. ADR-0001 already puts the layers below the UI in pure Dart packages.

Flutter leaks inwards in two usual places: view models (`ChangeNotifier`, see ADR-0004) and repositories built directly on Flutter plugins such as `shared_preferences`.

## Options considered

1. **Only the domain is a package; layers 2 to 4 are folders in `lib/`**: the least setup. Con: layers 2 and 3 can import Flutter, and only review catches it.
2. **Layers 1 and 2 are packages; layer 3 is a folder in `lib/adapters/`, guarded by an architecture test, and its repositories use `shared_preferences` directly**: fewer packages. Con: layer 3 depends on a Flutter plugin and relies on a test, not the compiler. This was the earlier text of this ADR.
3. **Layers 1, 2 and 3 are packages (layer 1 split in two); layer 4 is the app**: the compiler protects layers 1 to 3. Con: more `pubspec.yaml` files and wiring. Anything that needs Flutter or the device must sit behind an interface of layer 3.

## Decision

Option 3.

| Layer | Location | Flutter? | May import |
| --- | --- | --- | --- |
| 1 Entities | `packages/hexa_engine` (generic engine) and `packages/hexa_variants` (the four variants) | No | the engine: `hexa_common`; the variants: the engine and `hexa_common` |
| 2 Use cases and ports | `packages/hexa_application` | No | `hexa_engine`, `hexa_common` |
| 3 Interface adapters | `packages/hexa_adapters` | No (pure Dart) | layers 1 and 2, `hexa_common` |
| 4 Frameworks and UI | `lib/frameworks/**` | Yes | layers 1 to 3 |
| Composition root | `lib/main.dart` | Yes | everything |
| Shared kernel | `packages/hexa_common` | No | nothing |

Supporting rules:

- **A package may import only what its `pubspec.yaml` declares.** `depend_on_referenced_packages: error` turns any other import into an analysis error, and CI runs `dart analyze --fatal-infos`.
- **Layer 3 reaches the device through its own interfaces.** It declares `IKeyValueStore` (read, write, delete, list keys; every answer is a `Result`) and `ISecureKeyValueStore` (the same, but a different type, so the tokens can only go to an encrypted store). The repositories (`LocalProgressRepository`, `LocalGameSessionRepository`, `LocalSettingsRepository`, `SecureAuthTokenRepository`) save through them. Sound is the same: `AudioFacade` plays through `ISoundPlayer`. Layer 4 implements these interfaces with the plugins, and the composition root chooses which one to use (Dependency Inversion).
- **Where the shared types live:** `Optional` and `Result` in `hexa_common`, `AppError` in `hexa_application`, `IObservable` in `hexa_adapters` (ADR-0004).
- **Architecture tests** read the source files and add no dependency: `test/architecture/dependency_rule_test.dart` in `hexa_engine`, `hexa_application` and `hexa_adapters`, `no_variant_conditionals_test.dart` in `hexa_engine`, and `variant_isolation_test.dart` in `hexa_variants`.

### Superseded: layer 3 using `shared_preferences` directly

An earlier version of this ADR, and ADR-0003 (deviation D6), let the repositories of layer 3 import `shared_preferences` directly ("one hop") and had no `IKeyValueStore`. The team reversed it. With a Flutter plugin inside layer 3, the compiler could no longer guarantee that layer 3 has no Flutter, the repository tests would need `flutter test`, and changing the library would mean editing the repositories. With `IKeyValueStore`, layer 3 stays pure Dart and a repository is tested with an in-memory store. That version must not be used.

## Consequences

- Easier: in the defense, "show me that the domain does not know Flutter" is answered by the `pubspec.yaml` files, not by a promise.
- Easier: swapping an adapter (`docs/EXTENSIBILITY.md`) touches only layer 4 and the composition root.
- Harder: more `pubspec.yaml` files, and an interface in layer 3 for every device capability.
- Not on `main` yet (planned): the layer 4 implementations of `IKeyValueStore`, `ISecureKeyValueStore` and `ISoundPlayer` (with `shared_preferences`, `flutter_secure_storage` and `audioplayers`), the `lib/frameworks/di/` folder, an architecture test for layer 4 (only the composition root may import `hexa_variants`), the HTTP gateways and the level readers of layer 3. Today `lib/frameworks/` holds only the app shell, the theme, the translations and a placeholder home screen.
- The class diagram and `docs/DESIGN_DECISIONS.md` still describe `lib/adapters/` and repositories that hold `SharedPreferences`. They must be updated (see ADR-0003).

## AI assistance

Drafted with Claude Code and amended to match the code on `main`. The team decides. `AI_USAGE.md` entry: pending.
