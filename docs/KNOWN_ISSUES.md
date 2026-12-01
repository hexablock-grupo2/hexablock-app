# Known issues and open questions (client)

Problems the team already knows about, so nobody has to rediscover them. Each one says where it is and the proposed fix. The decisions themselves are in [`DESIGN_DECISIONS.md`](DESIGN_DECISIONS.md).

- **Severity:** **High** = affects a required deliverable or blocks other work. **Medium** = must be fixed before the delivery. **Low** = polish.
- **When an issue is fixed,** move it to "Recently resolved" in the same pull request.
- **Last updated:** 2026-12-01, with class diagram v3.

## 1. Questions for the professor

| ID | Question | What depends on the answer |
| --- | --- | --- |
| Q1 | May immutable domain values (board, score, ids) reach the view models, or must every use case response be a DTO? | A5: with strict DTOs, each variant needs extra classes in layer 2 |
| Q2 | Should the class diagram draw the composition root (`main.dart`)? | Where the Singleton by injection, the aspects and the variant registration become visible (G-09) |
| Q3 | Hexa Merge: victory on the target tile (§1.4) or an endless game (§5.1)? | R1: today it is endless; the change only touches `MergeRules.evaluate` |
| Q4 | May a layer 3 repository use the storage library directly (for example `SharedPreferences`), or must the library sit behind another port implemented in layer 4? | F4 and K-01 |

## 2. Disagreements to settle between branches

`feat/frontend` (the Flutter app) was built against an earlier draft of the class diagram. These are the points where it and the current design differ.

| ID | Severity | Issue | Where | Proposed fix |
| --- | --- | --- | --- | --- |
| K-01 | High | The class diagram's adapters use storage, HTTP and audio libraries directly (one hop). ADR-0002 and ADR-0003 (D6) want those libraries behind extra driver ports (`IKeyValueStore`…) with wrappers in layer 4, and `test/architecture` forbids any library in `lib/adapters`. Both cannot be true. | Class diagram, layer 3 repositories and gateways; `feat/frontend` ADR-0002, ADR-0003, `test/architecture/import_rules.dart` | Ask Q4. Then either allow the libraries only in `lib/adapters/data/` (view models stay pure), or add the driver ports to the diagram. Record the answer in ADR-0002. Write no real adapter until then. |
| K-02 | Medium | ADR-0001 and ADR-0002 put the four variants inside `hexa_engine`; the team decided a separate `hexa_variants` package (S1). | `feat/frontend` ADR-0001, ADR-0002 | Amend both ADRs. |
| K-03 | Medium | ADR-0003 (D2) replaces `Optional<T>` with nullable `T?`, and the view models use `String? levelId`. The team decided `Optional<T>` (D14). | `feat/frontend` ADR-0003; view models | Amend D2. Use `Optional` from `hexa_common` when integrating. |
| K-04 | Medium | ADR-0004 plans to move `Result` and `AppError` into `hexa_engine`. `Result` now lives in `hexa_common`, and `AppError` belongs to layer 2 (A4). `Result` exists twice: in the app (`lib/adapters/presentation/common/`) and in `hexa_common`. | `feat/frontend` ADR-0004 | Amend ADR-0004. When integrating, delete the app's `Result`, use the one in `hexa_common`, and move `AppError` to `hexa_application`. |
| K-05 | Medium | View models call driven ports declared in layer 3 (`ILevelCatalog`, `ISettingsStore`, `IAudioControl`, `ILeaderboardGateway`, `IAuthGateway`) instead of going through use cases. It is expected while layer 2 does not exist, but no ADR records it. | `feat/frontend` `lib/adapters/presentation/` | Record it in ADR-0004 as temporary. When `hexa_application` exists, move the ports there and switch the view models to `ICommandService` / `IQueryService`. |
| K-06 | Medium | `FakeLevelCatalog` contains the level-unlocking rule ("level ≤ completed + 1"), which is a domain rule (`ILevelUnlockPolicy`). | `feat/frontend` `fakes/fake_level_catalog.dart` | Remove it from the fake when integrating. |
| K-07 | Medium | `IAuthGateway`'s comment plans that the HTTP adapter also stores the tokens. In the design, `LoginUseCase` stores them through `IAuthTokenRepository`. | `feat/frontend` `auth/auth_gateway.dart` | Keep token storage behind its own port. |
| K-08 | Low | Names differ: `ISettingsStore` (code) and `ISettingsRepository` (diagram); `ILevelCatalog` (code, really a query) and `ILevelRepository` (diagram, a driven port). | `feat/frontend` | Use the diagram's names. |

## 3. Gaps in the class diagram (v3)

| ID | Severity | Issue | Proposed fix |
| --- | --- | --- | --- |
| G-01 | Medium | The game result reaches neither `SaveProgress` nor `ResultViewModel`, and nobody deletes the saved game when a game ends. | `SaveProgressUseCase` takes the result from the active session through `IGameSessionRepository`, records the progress and deletes the saved game. `ActiveGameResponse` carries `result: Optional<GameResult>`. |
| G-02 | Medium | `GameSession` does not have the `IStarRating` that the factory creates, so nothing computes `GameResult.stars`. | Add `starRating: Optional<IStarRating<TState>>` to `GameSession`. |
| G-03 | Medium | `refreshFromRemote()` has no caller, and it cannot be implemented as drawn: `LevelRepository` only knows `ILevelSource`, which has no refresh. | Remove it. `CachedRemoteLevelSource` refreshes itself when its cache is stale. |
| G-04 | Medium | No use case reads the settings, so the saved language and mute state cannot be shown or applied at start-up, and nothing starts the music. | Add a `GetSettings` query for `SettingsViewModel` and for start-up. |
| G-05 | Medium | Types used in signatures but never drawn: `LevelRef`, `UserSettings`, `SlideOutcome<TCell>`, `JsonMap`, and the command and query messages (`StartGame`, `ApplyMove<TMove>`…). | Draw them, or return `List<LevelId>` instead of `LevelRef`. |
| G-06 | Low | `LeaderboardViewModel` has no source for the list of levels its filter offers. | Give it the `GetLevelSelection` query. |
| G-07 | Low | No class implements `IUndoable`, `IRedoable` or `ITimed`. | Draw the three implementations, or add a note. |
| G-08 | Low | The per-variant `ICellViewMapper` and `IGestureToMoveMapper` implementations are not drawn, although §4.1 asks to show how each variant instantiates the generics. | Draw the eight classes. |
| G-09 | Low | Nothing shows who registers `AudioEventListener` with the engine, because the composition root is not drawn. | Depends on Q2. |
| G-10 | Low | The use case realizations of `ICommandService` / `IQueryService` have no «bind» labels. The PlantUML copy does not mark the ports (the SVG does, in green). | Add the labels and a port marker to the generator. |
| G-11 | Low | Reading the leaderboard is public in the design, while an earlier note said it needed a session. | Confirm: reading is public, uploading results needs a session. |

## 4. Missing deliverables and work

| ID | Severity | Issue | Proposed fix |
| --- | --- | --- | --- |
| M-01 | Medium | The layers diagram (§4.2) and the extensibility diagram (§4.3) are not in the repository, neither as image nor as editable source. The old drafts use outdated names. They are quick to do, and the team will draw them once the class diagram is final. | Rebuild both with the names of class diagram v3. The extensibility diagram must list every class a fifth variant adds, including its state serializer and its cell and gesture mappers, and show the real registration (`VariantCatalog.register(PlayableVariant…)`). "New piece shape" must point to a class that exists. |
| M-02 | Medium | Layer 2 (`hexa_application`) does not exist yet, and the integration of the app with the domain depends on it. | Next steps after the board and the engine contracts. |
| M-03 | Medium | `EXTENSIBILITY.md` still has TODOs and links an image that does not exist. Adding a variant today also touches `main.dart`'s hint map and the ARB text files, which the document must list. | Complete it together with M-01. |
| M-04 | Medium | The README sections required by §6.1 (architecture, generic engine with its bounded generics, patterns, SOLID examples, AOP…) are still TODO. | Write them from `DESIGN_DECISIONS.md`. |
| M-05 | Low | `SCORING.md` does not have the formulas yet. | Write them from R1 to R6 once confirmed. |
| M-06 | Low | The project license and the list of third-party licences are missing. | Decide P6 and list every package, font, sound and image. |
| M-07 | Low | The `dart-packages` CI check is not required on `main` yet. | Add it to the `main` ruleset after PR #7 is merged. |

## 5. Recently resolved

| Issue | Resolution |
| --- | --- |
| `HighScoreProgressModel` had to implement level unlocking, which it never needs | Level unlocking moved to `ILevelUnlockPolicy` (D13, diagram v3) |
| The statement's `IGameRules` was missing from the class diagram | Added; `GameRulesTemplate` implements it (D4, diagram v3) |
| Hexa Merge victory on the target tile versus an endless game | Endless for now (R1, diagram v3); the professor still has to confirm (Q3) |
| The PlantUML copy said "generated", but the generator was not in the repository | Model, generator and viewer are in `docs/diagrams` (N4) |
| Release format | Both an APK and a PWA; the professor can play on another device (P5) |
| Hexa Sort: what is removed when a stack reaches 10 tiles of the same colour | The 10 tiles; decided by the team (R3) |
| Where the tests go | The professor asked for tests on the backend (P4) |
| `Optional` and `Result` lived in the domain, so the app had to import the domain to use them | They moved to `packages/hexa_common`, which every layer may use (D14) |
