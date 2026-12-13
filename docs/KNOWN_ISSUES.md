# Known issues and open questions (client)

Problems the team already knows about, so nobody has to rediscover them. Each one says where it is and the proposed fix. The decisions themselves are in [`DESIGN_DECISIONS.md`](DESIGN_DECISIONS.md).

- **Severity:** **High** = affects a required deliverable or blocks other work. **Medium** = must be fixed before the delivery. **Low** = polish.
- **When an issue is fixed,** move it to "Recently resolved" in the same pull request.
- **Last updated:** 2026-12-13.

## 1. Questions for the professor

| ID | Question | What depends on the answer |
| --- | --- | --- |
| Q1 | May immutable domain values (board, score, ids) reach the view models, or must every use case response be a DTO? | A5: today responses carry domain values (`ActiveGameResponse`) and the view models turn them into view values; with strict DTOs, each variant needs extra classes in layer 2 |
| Q2 | Should the class diagram draw the composition root (`main.dart`)? | Following §4.1, the focused core class diagram omits low-level Flutter widgets and the composition root to keep business logic and layer boundaries readable; `AppComposition` is documented in `README.md` and `clean-architecture-layers.svg`. |
| Q3 | Hexa Merge: victory on the target tile (§1.4) or an endless game (§5.1)? | R1: today it is endless (`SCORING.md`); a target is a new rules class wrapping `MergeRules` plus a new factory and one registration (`docs/EXTENSIBILITY.md`) |
| Q4 | The team put a pure Dart interface in layer 3 for what needs a plugin (F4, ADR-0002), instead of the one-hop design on the whiteboard. Does the professor accept that? | F4: the team has decided; this only confirms it for the defense |

## 2. Disagreements to settle between branches

None open. `feat/frontend` was built against an earlier draft of the class diagram; every point where it differed (K-01 to K-08) is closed. See "Recently resolved".

## 3. Gaps in the class diagram

| ID | Severity | Issue | Proposed fix |
| --- | --- | --- | --- |
| G-07 | Low | The internal session views implementing `IUndoable`, `IRedoable`, and `ITimed` are omitted from the focused core class diagram to keep Layer 1 uncluttered; `GameSession` exposes those interfaces directly. | Keep omitted per §4.1 or expand in a follow-up sheet if requested. |
| G-10 | Low | The generated PlantUML export (`src/class-diagram.puml`) does not color-code port stereotypes, whereas the official SVG (`img/class-diagram.svg`) and `viewer.html` highlight ports in green and direct relations interactively. | Optional styling enhancement for the PlantUML export. |
| G-11 | Low | Reading the leaderboard is public in the design, while an earlier note said it needed a session. | Confirm: reading is public, uploading results needs a session. |

## 4. Missing deliverables and work

| ID | Severity | Issue | Proposed fix |
| --- | --- | --- | --- |
| M-07 | Low | The `main` ruleset (read with `gh api repos/hexablock-grupo2/hexablock-app/rules/branches/main`) requires one approval, resolved conversations, linear history, rebase merge only, an up-to-date branch and the `commitlint` check. It does not require `dart-packages` or `flutter-app`. | Add them to the ruleset. |

## 5. Known limits

Things that work as the team decided, but that a player or the jury could take for bugs.

- "Reset progress" clears this device only, and only for the current account. If the player is logged in, the next sync brings it back from the account, because the API has no delete. The list of results already sent is kept, so the leaderboard does not get them twice. A sync that is already running when the player resets can write the progress back: reset and sync should not run at the same time.
- Progress belongs to an account, but a game left half played does not: it belongs to the phone. A player who logs in as another account can continue it, and its result goes to the account that finishes it. The settings are shared in the same way. The team accepted this limit in ADR-0002.
- Hexa Merge undo does not rewind the random generator, by team decision: after an undo, the next new tile can be different.
- The welcome flow, light/dark selector, theme unlocks, alerts, and animations have been tested manually on an Android emulator; physical-device feel (haptic buzz strength, speaker volume balance, and physical-screen drag distance of 70 logical pixels) remains subject to device testing.
- The outline of a carried piece comes from the move check, which is asked after each turn. Until the answer for a gesture is known, the piece is carried without an outline, and when the player lets go the game decides. The same holds for the hint of a player who is stuck: it needs the answer of the move check, and no hint is shown when the game has none to give. Only a phone can tell whether 5 seconds of quiet and 2.6 seconds of hint feel right.
- Each new per-game strategy (such as the turn animation or the idle hint) edits several constructors: `IVariantModule`, `PlayableVariant`, `GameViewModel` and the wiring. A `VariantPresentation` value that groups the mappers of a game would make the next one a single change. The team knows it and left it as is.
- `AudioBackend` mixes two jobs, effects and loops, so `PluginSoundPlayer` and `SeamlessMusic` each implement the half they do not use. Left as is.
- `AudioEventListener.defaultSounds` is only read by tests; the game reads the rows of each module's `sounds()`. Left as is.
- A failed turn animation or a failed move check is swallowed without a log: the game goes on without the animation or without the outline, by design, but nobody sees why. A log line would help find it.
- A mute that is tapped while a music track is still loading waits for the track to finish loading before it takes effect.
- After the first overlap of the music, the music holds no audio focus. Only a player that starts in silence takes the focus (a new player that took it would make Android pause the one that fades out), and the players that start the overlaps do not. So a phone call, or another app that plays sound without hiding ours, does not pause the music. The app going to the background still pauses the game and the music.
- The automated online tests (login, sync, leaderboards) run against a fake server. The API is now hosted at `https://hexablock-api.vercel.app` and wired into the web build (`https://hexablock-app.vercel.app`), while full manual gameplay testing against it on a real phone is still pending.
- The Pact tests against the API are not written.
- Log out only deletes the tokens on this device. The server is not told, so the session is not closed there. The tokens hold only an account id, so the account screen says that someone is logged in but not which account.
- The web build (`https://hexablock-app.vercel.app`) is deployed for browser previews, while Android APK remains the main delivery target (P5).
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
| G-05, G-08, G-09, G-12: the class diagram was behind the code (old names, no layer 3 types, no per-variant mappers, no composition root, no message types) | The diagram was redrawn from the code. `docs/diagrams/tools/check-model.mjs` compares it with the Dart sources and finds no difference. `JsonMap` is a type alias, so it has no box |
| M-01: the layers and extensibility diagrams were missing | `docs/diagrams/img/clean-architecture-layers.svg` and `extensibility-diagram.svg`, with their sources in `docs/diagrams/src/`. The extensibility drawing shows the example Hexa Fill and the registration line |
| M-03: `docs/EXTENSIBILITY.md` was a template | It has a worked example of a fifth game, with every step checked against the code, and a table of small rule changes |
| M-04: the README sections of §6.1 were placeholders | The README has every required section and embeds all three §4 diagrams |
| M-06: no `LICENSE` file, and the licence decision was proposed | The `LICENSE` file (MIT) exists and P6 is decided. The code dependencies are declared in each `pubspec.yaml` and keep their own licences (`THIRD_PARTY_NOTICES.md`) |
| `HighScoreProgressModel` had to implement level unlocking, which it never needs | Level unlocking moved to `ILevelUnlockPolicy` (D13, diagram v3) |
| The statement's `IGameRules` was missing from the class diagram | Added; `GameRulesTemplate` implements it (D4, diagram v3) |
| Hexa Merge victory on the target tile versus an endless game | Endless for now (R1, diagram v3); the professor still has to confirm (Q3) |
| The PlantUML copy said "generated", but the generator was not in the repository | Model, generator and viewer are in `docs/diagrams` (N4) |
| Release format | An APK for an Android phone. The web build is not a delivery target: the release workflow tries to publish it, may fail there without blocking the APK, and has never run (P5) |
| Hexa Sort: what is removed when a stack reaches 10 tiles of the same colour | The 10 tiles; decided by the team (R3) |
| Where the tests go | Backend first, as the professor asked, and every client package has tests and a coverage gate (P4) |
| `Optional` and `Result` lived in the domain, so the app had to import the domain to use them | They moved to `packages/hexa_common`, which every layer may use (D14) |
