# Known issues and open questions (client)

Problems the team already knows about, so nobody has to rediscover them. Each one says where it is and the proposed fix. The decisions themselves are in [`DESIGN_DECISIONS.md`](DESIGN_DECISIONS.md).

- **Severity:** **High** = affects a required deliverable or blocks other work. **Medium** = must be fixed before the delivery. **Low** = polish.
- **When an issue is fixed,** move it to "Recently resolved" in the same pull request.
- **Last updated:** 2026-12-10, with class diagram v4.

## 1. Questions for the professor

| ID | Question | What depends on the answer |
| --- | --- | --- |
| Q1 | May immutable domain values (board, score, ids) reach the view models, or must every use case response be a DTO? | A5: today responses carry domain values (`ActiveGameResponse`) and the view models turn them into view values; with strict DTOs, each variant needs extra classes in layer 2 |
| Q2 | Should the class diagram draw the composition root (`main.dart`)? | Where the Singleton by injection, the aspects and the variant registration become visible (G-09) |
| Q3 | Hexa Merge: victory on the target tile (§1.4) or an endless game (§5.1)? | R1: today it is endless (`SCORING.md`); the change only touches `MergeRules.evaluate` |
| Q4 | The team put a pure Dart interface in layer 3 for what needs a plugin (F4, ADR-0002), instead of the one-hop design on the whiteboard. Does the professor accept that? | F4: the team has decided; this only confirms it for the defense |

## 2. Disagreements to settle between branches

None open. `feat/frontend` was built against an earlier draft of the class diagram; every point where it differed (K-01 to K-08) is closed. See "Recently resolved".

## 3. Gaps in the class diagram (v4)

| ID | Severity | Issue | Proposed fix |
| --- | --- | --- | --- |
| G-05 | Medium | Types used in signatures but never drawn: `LevelRef`, `UserSettings`, `JsonMap`, and the command and query messages (`StartGame`, `ApplyMove<TMove>`…). | Draw them, or return `List<LevelId>` instead of `LevelRef`. |
| G-07 | Low | No class implements `IUndoable`, `IRedoable` or `ITimed` in the diagram. In the code, the session's undo, redo and timer views implement them. | Draw the three implementations, or add a note. |
| G-08 | Low | The per-variant `ICellViewMapper`, `IGestureToMoveMapper` and `IGamePanelMapper` implementations are not drawn, although §4.1 asks to show how each variant instantiates the generics. | Draw the twelve classes. |
| G-09 | Low | Nothing shows who registers `AudioEventListener` with the engine, because the composition root is not drawn. | Depends on Q2. |
| G-10 | Low | The use case realizations of `ICommandService` / `IQueryService` have no «bind» labels. The PlantUML copy does not mark the ports (the SVG does, in green). | Add the labels and a port marker to the generator. |
| G-11 | Low | Reading the leaderboard is public in the design, while an earlier note said it needed a session. | Confirm: reading is public, uploading results needs a session. |
| G-12 | Medium | Version 4 is behind the code: layer 3 is drawn as `lib/adapters/`, repositories as `SharedPrefs*Repository` holding `SharedPreferences`, `AudioFacade` holding an `AudioPlayer`, and three decorators that do not exist. Many layer 3 types are missing (`IObservable`, `IVariantModule`, `ISoundPlayer`, `IKeyValueStore`, `HexaApiClient`, `UseCaseAspects`…). The full list is in ADR-0003. | Update `docs/diagrams/src/class-model.mjs` and rebuild the diagram. |

## 4. Missing deliverables and work

| ID | Severity | Issue | Proposed fix |
| --- | --- | --- | --- |
| M-01 | Medium | The layers diagram (§4.2) and the extensibility diagram (§4.3) are not in the repository, neither as image nor as editable source. The old drafts use outdated names. | Draw both with the names of the code. The extensibility diagram must list every class a fifth variant adds (its state serializer, level reader, three mappers and `IVariantModule`) and show the real registration: one `register` line per module in the composition root. |
| M-07 | Low | The `main` ruleset requires only the `commitlint` check. `dart-packages` and `flutter-app` are not required yet. | Add them to the ruleset. |

## 5. Known limits

Things that work as the team decided, but that a player or the jury could take for bugs.

- "Reset progress" clears this device only, and only for the current account. If the player is logged in, the next sync brings it back from the account, because the API has no delete. The list of results already sent is kept, so the leaderboard does not get them twice. A sync that is already running when the player resets can write the progress back: reset and sync should not run at the same time.
- Progress belongs to an account, but a game left half played does not: it belongs to the phone. A player who logs in as another account can continue it, and its result goes to the account that finishes it. The settings are shared in the same way. The team accepted this limit (ADR-0002).
- Hexa Merge undo does not rewind the random generator, by team decision: after an undo, the next new tile can be different.
- Hexa Lines caps the streak bonus at 4, not the multiplier, by team decision: the multiplier is the lines of the turn plus a streak bonus of at most 4, so it can go above 4.

## 6. Recently resolved

| Issue | Resolution |
| --- | --- |
| K-01: adapters using the libraries directly (one hop) against extra driver ports | The team reversed the one-hop idea. Layer 3 is the pure Dart package `hexa_adapters`; `IKeyValueStore`, `ISecureKeyValueStore`, `ISoundPlayer` and `IAssetReader` are its interfaces, and layer 4 implements them. `package:http` is used directly because it is pure Dart (F4, ADR-0002) |
| K-02: ADR-0001 and ADR-0002 put the variants inside `hexa_engine` | Both ADRs now name the separate `hexa_variants` package (S1) |
| K-03: ADR-0003 replaced `Optional<T>` with `T?` | Deviation dropped. `Optional` comes from `hexa_common` and the code has no nullable public signatures (D14, ADR-0003 D2) |
| K-04: `Result` twice, and `AppError` planned for `hexa_engine` | `Result` is only in `hexa_common` and `AppError` is in `hexa_application` (A4, ADR-0004) |
| K-05: view models calling driven ports instead of use cases | Every view model takes `ICommandService` or `IQueryService` (the game ones through `GameUseCases`) |
| K-06: the level-unlocking rule inside `FakeLevelCatalog` | The fake was not ported. `GetLevelSelectionUseCase` applies the variant's `ILevelUnlockPolicy` |
| K-07: the HTTP adapter storing the tokens | `LoginUseCase` stores them through `IAuthTokenRepository`, and `SecureAuthTokenRepository` keeps them in the secure store. `HexaApiClient` only reads and refreshes them, through `IAuthTokenSource` |
| K-08: names `ISettingsStore` and `ILevelCatalog` | The code uses the diagram's names, `ISettingsRepository` and `ILevelRepository` |
| G-01: the game result reached neither the progress nor the result screen | `FinishedGameRecorder` records the result and then deletes the saved game; `ActiveGameResponse` carries `result` |
| G-02: `GameSession` had no star rating | `GameSession` receives an `Optional<IStarRating>` from the variant's factory and computes `GameResult.stars` |
| G-03: `refreshFromRemote()` had no caller | `GetLevelSelectionUseCase` calls it, and `LevelRepository` forwards it to `ILevelSource.refresh` |
| G-04: no use case read the settings | `GetUserSettings` exists, for the settings screen and for applying them when the app opens |
| G-06: the leaderboard filter had no list of levels | `LeaderboardViewModel` uses the `GetLevelSelection` query |
| M-02: layer 2 did not exist | `hexa_application` has the use cases and the ports |
| M-05: `SCORING.md` had no formulas | It has the formulas of the four variants, with a worked example each |
| M-03: `docs/EXTENSIBILITY.md` was a template | It has a worked example of a fifth game, with every step checked against the code, and a table of small rule changes |
| M-04: the README sections of §6.1 were TODO | The README has every required section |
| M-06: no `LICENSE` file, and the licence decision was proposed | The `LICENSE` file (MIT) exists and P6 is decided. The code dependencies are declared in each `pubspec.yaml` and keep their own licences (`THIRD_PARTY_NOTICES.md`) |
| `HighScoreProgressModel` had to implement level unlocking, which it never needs | Level unlocking moved to `ILevelUnlockPolicy` (D13, diagram v3) |
| The statement's `IGameRules` was missing from the class diagram | Added; `GameRulesTemplate` implements it (D4, diagram v3) |
| Hexa Merge victory on the target tile versus an endless game | Endless for now (R1, diagram v3); the professor still has to confirm (Q3) |
| The PlantUML copy said "generated", but the generator was not in the repository | Model, generator and viewer are in `docs/diagrams` (N4) |
| Release format | Both an APK and a PWA; the professor can play on another device (P5) |
| Hexa Sort: what is removed when a stack reaches 10 tiles of the same colour | The 10 tiles; decided by the team (R3) |
| Where the tests go | Backend first, as the professor asked, and every client package has tests and a coverage gate (P4) |
| `Optional` and `Result` lived in the domain, so the app had to import the domain to use them | They moved to `packages/hexa_common`, which every layer may use (D14) |
