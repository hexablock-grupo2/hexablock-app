# ADR-0002: Map the Clean Architecture layers to packages and folders

- **Status:** Accepted
- **Date:** 2026-11-28 (amended 2026-12-10, accepted 2026-12-13)
- **Deciders:** MDiSc, manu-neg, marid29

## Context

§3.4 requires four concentric layers with dependencies pointing inwards only, and §4.2 requires a diagram that places every component in a layer. ADR-0001 already puts the layers below the UI in pure Dart packages.

Flutter leaks inwards in two usual places: view models (`ChangeNotifier`, see ADR-0004) and repositories built directly on Flutter plugins such as `shared_preferences`.

## Options considered

1. **Only the domain is a package; layers 2 to 4 are folders in `lib/`**: the least setup. Con: layers 2 and 3 can import Flutter, and only review catches it.
2. **Layers 1 and 2 are packages; layer 3 is a folder in `lib/adapters/`, guarded by an architecture test, and its repositories use `shared_preferences` directly**: fewer packages. Con: layer 3 depends on a Flutter plugin and relies on a test, not the compiler. This was the earlier text of this ADR.
3. **Layers 1, 2 and 3 are packages (layer 1 split in two); layer 4 is the app**: the compiler protects layers 1 to 3. Con: more `pubspec.yaml` files and wiring. Anything that needs Flutter or the device must sit behind an interface of layer 3; a pure Dart library does not.

## Decision

Option 3.

| Layer | Location | Flutter? | May import |
| --- | --- | --- | --- |
| 1 Entities | `packages/hexa_engine` (generic engine) and `packages/hexa_variants` (the four variants) | No | the engine: `hexa_common`; the variants: the engine and `hexa_common` |
| 2 Use cases and ports | `packages/hexa_application` | No | `hexa_engine`, `hexa_common` |
| 3 Interface adapters | `packages/hexa_adapters` | No (pure Dart) | layers 1 and 2, `hexa_common`, `http`, `meta` |
| 4 Frameworks and UI | `lib/frameworks/**` | Yes | layers 1 to 3, except `hexa_variants` |
| Composition root | `lib/main.dart` and `lib/frameworks/di/` | Yes | everything, including `hexa_variants` |
| Shared kernel | `packages/hexa_common` | No | nothing |

Supporting rules:

- **A package may import only what its `pubspec.yaml` declares.** `depend_on_referenced_packages: error` turns any other import into an analysis error, and CI runs `dart analyze --fatal-infos`.
- **Only what needs Flutter or the device sits behind an interface of layer 3.** It declares `IKeyValueStore` (read, write, delete, list keys; every answer is a `Result`), `ISecureKeyValueStore` (the same, but a different type, so the tokens can only go to an encrypted store), `ISoundPlayer` and `IAssetReader`. The repositories (`LocalProgressRepository`, `LocalGameSessionRepository`, `LocalSettingsRepository`, `SecureAuthTokenRepository`) save through the first two, `AudioFacade` plays through `ISoundPlayer`, and the level sources read through `IAssetReader`. Layer 4 implements these interfaces with the plugins, and the composition root chooses which one to use (Dependency Inversion).
- **A pure Dart library is used directly.** Layer 3 uses `package:http` in `HexaApiClient`, which receives an `http.Client` from outside, so a test passes a fake one. It needs no interface, because `http` has no Flutter or device code. The token and its refresh live in `HexaApiClient`.
- **Layer 4 imports `hexa_variants` only from the composition root**, so no screen can depend on a concrete variant.
- **Where the shared types live:** `Optional` and `Result` in `hexa_common`, `AppError` in `hexa_application`, `IObservable` in `hexa_adapters` (ADR-0004).
- **Architecture tests** read the source files and add no dependency: `test/architecture/dependency_rule_test.dart` in `hexa_engine`, `hexa_application` and `hexa_adapters`, `no_variant_conditionals_test.dart` in `hexa_engine`, and `variant_isolation_test.dart` in `hexa_variants`.

### Progress belongs to an account

The progress and the list of results already sent belong to an account, not to the phone. Without this, a second player who logs in on the same phone would get the progress of the first one and would send it to the server as their own. Layer 3 keeps them apart with `OwnedKeyValueStore`, an `IKeyValueStore` that puts the prefix of the owner in front of every key, so the repositories stay as they were and know nothing about accounts. `ProgressOwners` remembers on the device which account owns the progress, and only a login changes it. Log out (a button on the account screen) deletes only the tokens on the device. After it, the last account is still the owner, so its progress stays visible and the player can go on offline. Progress played before anyone logged in is inherited by the first account that logs in. Details and key names are in the README of `hexa_adapters`.

Accepted limit: a game left half played is not part of this. The saved game belongs to the phone, not to the account, so a player who logs in as another account can continue it, and its result goes to the account that finishes it. The same goes for the settings.

### Superseded: layer 3 using `shared_preferences` directly

An earlier version of this ADR (update of 2026-12-02), and ADR-0003 (deviation D6), let the repositories of layer 3 import `shared_preferences` directly ("one hop") and had no `IKeyValueStore`. The team reversed it on 2026-12-10. With a Flutter plugin inside layer 3, the compiler could no longer guarantee that layer 3 has no Flutter, the repository tests would need `flutter test`, and changing the library would mean editing the repositories. With `IKeyValueStore`, layer 3 stays pure Dart and a repository is tested with an in-memory store. That version must not be used.

The cost: for the repositories and the sound there are two hops (layer 3 interface, then the layer 4 class) and one interface per device capability. That departs from the one-hop design on the professor's whiteboard (`docs/DESIGN_DECISIONS.md`, F4); the class diagram in the repository draws the two hops. The reversal pays this cost to keep layer 3 free of Flutter.

## Consequences

- Easier: in the defense, "show me that the domain does not know Flutter" is answered by the `pubspec.yaml` files, not by a promise.
- Easier: swapping an adapter (`docs/EXTENSIBILITY.md`) touches only layer 4 and the composition root, except the HTTP library, which layer 3 uses directly.
- Harder: more `pubspec.yaml` files, and an interface in layer 3 for every device capability.
- Layer 4 implements those interfaces in `lib/frameworks/platform/`: `PreferencesKeyValueStore` (`shared_preferences`), `SecureStorageKeyValueStore` (`flutter_secure_storage`), `PluginSoundPlayer` (`audioplayers`) and `BundleAssetReader` (the asset bundle). The `http.Client` given to `HexaApiClient` is created in `lib/frameworks/di/`, which holds the composition root, and `test/architecture/app_dependency_rule_test.dart` guards layer 4.
- The class diagram in `docs/diagrams` was redrawn from the code, so it shows `packages/hexa_adapters` and repositories over `IKeyValueStore` (see ADR-0003).

## AI assistance

Drafted with Claude Code and amended to match the implemented four-layer package boundaries. Reviewed and accepted by the team (`AI_USAGE.md` Entries 001, 033, 037).
