# AI Usage

> Required by section 7.2 of the project statement. Every significant use of AI must be logged here.
> The team is responsible for all delivered code and must be able to explain any part of it.
>
> **Scope of the task log.** Following the course professor's guidance, this log covers AI use on what the course evaluates: game and API logic, architecture, generics, patterns, project structure and tests. Queries and tooling setup (GitHub settings, CI housekeeping, repository configuration) also used AI but are not logged task by task.

## 1. Tools used

| Tool | Model / version | Role in our workflow | Used by |
| --- | --- | --- | --- |
| Claude (claude.ai Project chat) | TODO | Architecture tutoring, design review, step-by-step guides | TODO |
| Claude Code (Code tab, Claude Desktop) | Claude Opus 5.5 (`claude-opus-5-5`), Claude Sonnet 5.5 (`claude-sonnet-5-5`) | Implementation assistance inside the repo, reviews, repository setup | MDiSc, marid29, manu-neg |
| TODO | TODO | TODO | TODO |

## 2. Task log

<!--
Copy this block for each significant use. Keep entries in chronological order.
"Prompt" can be a literal transcript or a faithful paraphrase.
"Modifications" and "Lessons" must be written by the team, never invented by the AI.
-->

### YYYY-MM-DD — Short task title

- **Task / problem:**
- **Tool and model:**
- **Prompt (literal or faithful paraphrase):**
- **Result obtained:**
- **Modifications made by the team:**
- **Lessons learned / limitations found:**
- **Related commits / PR:**

### 2026-11-28 — Frontend kickoff plan and step 0 ADRs (client)

- **Task / problem:** Before starting the Flutter frontend on `feat/frontend`, assess what was already defined versus missing (repo, statement, agentic guide, class plan, v0 diagrams viewer). Propose a step-by-step frontend plan based on the statement's visual mockups rather than a generic UI, then draft the step 0 architecture decisions as ADRs.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):**
  1. "Read CLAUDE.md, `.claude/` and `docs/`, plus the statement PDF, the agentic development guide, the class plan PDF and `diagrams-viewer.html`. Give a short summary of what is defined versus missing, and propose a step-by-step plan to start the frontend, avoiding a generic interface and using the statement's reference instead, while respecting the project rules. Do not edit files yet."
  2. "Use ChangeNotifier and the v0 model as the base. First show me what the `origin/chore/add-agent-team` branch contains without merging it. Then start step 0. If ChangeNotifier conflicts with the Clean Architecture dependency rule, explain it in the ADR and propose the solution. Leave the ADRs as Proposed and show them to me before committing."
  3. "Commit with docs(adr): ..., do not push yet. Do not change the status; leave them Proposed because the team has not reviewed them."
- **Result obtained:**
  - Gap summary: no code, CLAUDE.md stack/commands/layer mapping still TODO, no ADRs, empty `docs/specs/` and `docs/diagrams/`, and the v0 class model (209 classes) lives outside the repo, marked as an unapproved draft.
  - 11-step frontend plan (ADRs → scaffold → design tokens from the statement mockups → presentation contracts with a fake view model → generic `HexBoardPainter` → generic gestures → game shell → screens and navigation → i18n → widget tests → wiring the real engine).
  - Five ADRs created, status Proposed:
    - `docs/adr/0001-use-flutter-with-pure-dart-engine-package.md`
    - `docs/adr/0002-map-clean-architecture-layers-to-packages-and-folders.md` (layers 1–2 as pure Dart packages, layers 3–4 in `lib/`, architecture test guarding layer 3)
    - `docs/adr/0003-adopt-class-model-v0-as-baseline.md` (seven explicit deviations D1–D7, e.g. `T?` instead of `Optional`, `CellView.layers` for Hexa Sort stacks, `SharedPreferences` behind a port)
    - `docs/adr/0004-use-changenotifier-only-at-the-framework-boundary.md`: identified that a view model extending `ChangeNotifier` makes layer 3 depend on Flutter (layer 4); proposed a pure Dart `IObservableViewModel` in layer 3, adapted to `ChangeNotifier` by a layer 4 bridge (GoF Adapter)
    - `docs/adr/0005-render-pointy-top-hexagons.md` (orientation inferred from the statement mockups, kept out of the domain)
- **Modifications made by the team:** We rejected Claude's change of the ADRs' status to Accepted and kept them as Proposed, because the team has not reviewed them yet.
- **Lessons learned / limitations found:** Claude interpreted "I accept the ADRs" as team approval; we need to be explicit about who approves and what status to set. The pointy-top orientation was inferred from the mockups and still has to be confirmed against the statement PDF.
- **Related commits / PR:** `1614c25`, `77afe26`, `2849dcc`, `d6c6c24`, `b57eaa8` (branch `feat/frontend`, not pushed; PR pending).

### 2026-11-28 — Flutter project scaffold (client)

- **Task / problem:** Create the Flutter app inside the existing repository (plan step 1, ADR-0001) without overwriting the repository's README or .gitignore, and verify that it builds and runs on the Android emulator.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):**
  1. "Use io.github.hexablockgrupo2 as the org, i18n from the start with flutter_localizations and intl, and the system font for now. Show me a short plan to get the first screen visible on the emulator and wait for my confirmation before creating the Flutter project."
  2. "Yes, create the Flutter project."
  3. "Yes, remove cupertino_icons."
- **Result obtained:**
  - Ran `flutter create --platforms android,ios --org io.github.hexablockgrupo2 --project-name hexablock_app` in a scratch folder. Copied `lib/`, `test/`, `android/`, `ios/`, `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml` and `.metadata` into the repository; nothing existing was overwritten.
  - Merged the Flutter entries into the existing `.gitignore` and removed the template's `cupertino_icons` dependency.
  - Verified with `flutter analyze` (no issues), `flutter test` (1 template test passing) and `flutter build apk --debug`. Installed and launched the APK on the emulator and checked it with a screenshot; the spaces in the repository path caused no problems.
- **Modifications made by the team:** I chose the org `io.github.hexablockgrupo2` and asked to remove `cupertino_icons`. We kept `compileSdk` 36 as Flutter sets it, instead of changing it to 37, so the whole team uses the same versions.
- **Lessons learned / limitations found:** The first build failed because Norton intercepts HTTPS, and API 36 and the NDK were missing. The AI's first fix (`Windows-ROOT`) did not work; the second one (a copy of the truststore with Norton's certificate) did, because it was tested before being applied. We documented it in `CONTRIBUTING.md` for the rest of the team.
- **Related commits / PR:** `9621753` (branch `feat/frontend`, not pushed; PR pending).

### 2026-11-28 — Layer dependency guard for the adapters layer (client)

- **Task / problem:** Enforce in an automated test that `lib/adapters` (layer 3) stays pure Dart and never depends on Flutter, plugins or the frameworks layer (ADR-0002, ADR-0004), since the Dart compiler only enforces this for separate packages.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):**
  1. "Continue with step 2 and show me the design before writing code."
  2. "Yes, implement it that way."
- **Result obtained:**
  - Proposed design, approved by the user: an allowlist instead of a denylist. A file in `lib/adapters` may only import a fixed set of pure `dart:` libraries, `package:hexablock_app/adapters/...`, and relative imports that resolve inside `lib/adapters/`.
  - Created `test/architecture/import_rules.dart` (`findLayerViolations`, `ImportViolation`).
  - Created `test/architecture/import_rules_test.dart` with 7 rule tests (Flutter, plugin, `dart:ui`, relative import into frameworks, `export`, and two allowed cases).
  - Created `test/architecture/layer_dependency_test.dart`, which scans `lib/adapters/**/*.dart`.
  - Verified with `flutter test test/architecture` (8/8 passing) and `flutter analyze` (no issues). Also checked that the guard actually fails, using a temporary file in `lib/adapters` that imported `package:flutter/foundation.dart`; the file was deleted afterwards.
  - Known limitation, stated in the design: the check is text-based (it reads import/export lines) rather than a full parse with `package:analyzer`.
- **Modifications made by the team:** None. I approved the allowlist design with a text-based check because it adds no dependencies.
- **Lessons learned / limitations found:** An import written in an unusual way (for example, split across several lines) could slip past the check; we accept that for this project, and the alternative would be `package:analyzer`. When `hexa_engine` and `hexa_application` exist, they must be added to the allowlist.
- **Related commits / PR:** `fb2d1d9` (branch `feat/frontend`, not pushed; PR pending).

### 2026-11-28 — Remaining frontend screens with fake data (client)

- **Task / problem:** Build the rest of the client UI on fake data while the engine is developed separately: settings, level selection, one generic game screen for the four variants, victory/defeat, sign-in/registration, leaderboard and navigation between all screens, respecting ADR-0002/0004/0005 and the layer guard test.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`), working autonomously from an approved plan.
- **Prompt (literal or faithful paraphrase):** "Work autonomously and build the rest of the frontend with fake data, one commit per screen: settings (language, mute sound and music, UI and view model state only), level selection for Hexa Fit and Hexa Sort, one generic GameScreen for the four variants with no switch per variant and a FakeGameViewModel, victory and defeat screens, sign-in and registration with validation, leaderboard by game and level, and navigation from the home screen. Respect the ADRs and the architecture test, all texts in Spanish and English ARB files, widget and view model tests for every screen, analyzer clean and tests green before each commit, no engine packages, no new dependencies (leave interfaces with fakes), push only feat/frontend, and end with an AI usage draft, a summary and emulator screenshots."
- **Result obtained:**
  - Nine commits (`599cf8d` to `bb5b7a3`): seven screens/steps plus two visual fixes found while checking the emulator screenshots.
  - Pure Dart view models and ports in `lib/adapters/presentation/` (settings, levels, game, result, auth, leaderboard) with fakes in `fakes/`.
  - Flutter screens in `lib/frameworks/presentation/`, `AppNavigator`, `HexaBlockRoot` (live language switch) and `AppDependencies` wired in `main.dart`.
  - Generic `GameScreen` driven by `GameScreenState`; `HexLayout.hexAt` (axial rounding) and swipe-to-direction mapping for input.
  - 121 tests passing, including end-to-end navigation tests; `flutter analyze` clean. Screenshots of every screen taken on the Android emulator.
  - Decisions taken by the AI and reported for review: the `IGameViewModel` contract, `hasLevels` in `VariantCardView`, a single result screen and a single account screen, the "Automatic" language option, the fake game rules.
- **Modifications made by the team:** The full plan was approved and the AI was left to work in autonomous mode. The decisions it took on its own remain pending review by the team, above all the `IGameViewModel` contract, which has to be agreed before the engine is implemented.
- **Lessons learned / limitations found:** Reviewing the emulator screenshots found visual errors that the tests did not catch. The fake game rules can be exploited (emptying and refilling a cell adds points), but they exist only for the demo. Next time, autonomous mode should be enabled earlier and several screens should be requested in a single plan.
- **Related commits / PR:** `599cf8d`, `c7cd2fd`, `8483404`, `4dd4b6a`, `913ed5e`, `2b0d9a3`, `7eb08e7`, `50f1c2d`, `bb5b7a3` (branch `feat/frontend`, pushed; PR pending).

### 2026-11-28 — View models aligned with the v0 class model (client)

- **Task / problem:** Make every view model follow the signatures of the v0 class model (`diagrams-viewer.html`) instead of the state-plus-notifications style used so far, without changing anything visual, and record the decision in ADR-0004.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "View models should follow the v0 diagram exactly. Review the signatures of IGameViewModel and the other v0 view models (for example, methods returning Result<GameScreenState> as in the diagram) and adjust the code to match. Keep the ObservableViewModel/ViewModelNotifier bridge only for changes that do not come from a player action, such as the timer. Where the v0 does not define something, follow the v0 style. Do not change anything visual. Update the tests, keep flutter analyze clean and all tests green, update the ADR-0004 note saying the v0 was followed, one commit per change and push only feat/frontend. At the end, explain briefly and simply what changed."
- **Result obtained:**
  - Added the v0 `Result<T, E>` (sealed, `Success`/`Failure`) and the `AppError` value object in `lib/adapters/presentation/common/`.
  - Aligned each view model with its v0 signatures, one commit each:
    - `IGameViewModel`: `start(level)`, `continueGame`, `play`, `undo`, `redo`, `pause`, `resume`, all returning `Result<GameScreenState, AppError>`; `GameScreenState` gains the v0 fields.
    - `HomeViewModel`: `games()` and `open()`, over the v0 `IPlayableVariant` and `VariantCatalog`.
    - `SettingsViewModel`: `changeLanguage` and `setMuted`.
    - `LevelSelectViewModel`: `slots(gameId)`.
    - `ResultViewModel`: `summary(): ResultView`, `nextLevel`, `retry` and `newGame`.
    - `LoginViewModel`: `login(LoginForm)` and `register(RegisterForm)`, renamed from `AuthViewModel`.
    - `LeaderboardViewModel`: `load(gameId, level)`.
  - The observable bridge is now used only by the game view model, for the timer.
  - Additions in the v0 style and deviations are recorded in a table in ADR-0004: `String` ids, `title()`/`preview()` in `IPlayableVariant`, a separate music mute, the `state` getter, `InvalidFormError`, etc.
  - Side effects: the home loading and error states were removed (the v0 `games()` cannot fail), and the saved mute is no longer applied to the audio at startup.
  - Verified with `flutter analyze` (no issues) and `flutter test` (129 passing). Screens were not re-checked on the emulator after this change.
  - The work was interrupted by a usage limit after the result screen step and finished afterwards.
- **Modifications made by the team:** All view models were aligned with the signatures of the v0 diagram, which was the agreed design.
- **Lessons learned / limitations found:** The v0 is followed as it is, and any deviation from it is consulted with the team first.
- **Related commits / PR:** `56fd63c`, `1439ca3`, `f6be0e3`, `e00917c`, `94442ce`, `6ee2df3`, `c3afc56`, `6edad2f`, `5c8849a` (branch `feat/frontend`, pushed; PR pending).

### 2026-11-29 — Domain layer foundations: `hexa_engine` package, CI and core value types (client)

- **Task / problem:** Start the client domain layer (layer 1) in the repository, following class diagram v2 and the agreed package layout (ADR-0002, with layer 1 split into the pure Dart packages `hexa_engine` and `hexa_variants`). This first, small PR creates `hexa_engine`, adds a CI check for Dart packages and implements the value types the rest of the engine builds on.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Act as the implementer of the domain layer. Write the code and its tests, explain briefly what you did, and wait for my approval or change requests before committing. Class diagram v2 is the source of truth. Split layer 1 into two pure Dart packages, `hexa_engine` (generic engine) and `hexa_variants` (the four variants), so the compiler stops the engine from importing a variant. Public signatures use `Optional<T>` instead of nullable `?`, and the code uses Dart's `Future` (the diagram keeps `Promise`). Keep `Optional` and `Result` inside the domain for now. Start with a small, reviewable PR: the package skeleton with strict analysis, a CI workflow for pull requests, `Optional` and `Result`, and axial hex coordinates and directions."
  Follow-up, after reviewing the first version: "Do not pin an old Dart version: use the SDK the project requires, the one that ships with the team's Flutter version. Leave tests out of this PR: the team is just starting to study testing and could not review them responsibly yet."
- **Result obtained:**
  - `packages/hexa_engine/`: pure Dart package with no runtime dependencies, the same SDK constraint as the Flutter app (`^3.14.0`) and strict analysis (`depend_on_referenced_packages` as an error). Dev dependency: `lints`.
  - `Optional<T extends Object>` (`Present` / `Empty`) and `Result<T, E extends Object>` (`Success` / `Failure`) as sealed classes, so a `switch` must handle both cases. The bounded generics and their reasons are in the package README.
  - `HexCoord` (axial coordinates: neighbour, distance and 60° rotation around a centre, with the reasoning behind each formula in the comments) and `HexDirection` (six directions, clockwise, with `opposite`).
  - `.github/workflows/dart-packages.yml`: on the latest stable Dart, runs `dart pub get --enforce-lockfile`, `dart format`, `dart analyze --fatal-infos` and, only when a package has a `test/` folder, `dart test`, for every package under `packages/`.
  - No tests in this PR (team decision). A temporary file importing Flutter made `dart analyze` fail, which shows the dependency rule is enforced by the compiler.
- **Modifications made by the team:**
  - Before the code: the team chose to split layer 1 into two packages on top of ADR-0002, and to use `Optional<T>` instead of nullable types. The code uses Dart's `Future`, while the diagram keeps the course's `Promise`. `Optional` and `Result` stay inside the domain for now.
  - After reviewing the first version, the team rejected two things. First, the tests: the team is just starting to study testing and could not review them responsibly, so they will come later. Second, the Dart SDK pinned to an older version, replaced by the SDK of the team's Flutter version (Flutter 3.50.1, Dart 3.14).
- **Lessons learned / limitations found:** TODO(team): what did you learn, or what did the AI get wrong or leave out?
- **Related commits / PR:** [#7](https://github.com/hexablock-grupo2/hexablock-app/pull/7)

### 2026-11-29 — Client class diagram v2 published in `docs/diagrams` (client)

- **Task / problem:** Publish the current client class diagram as §4 requires: a high-resolution image plus an editable source in `/docs`, in English like the rest of the repository.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Add the current version of the client class diagram to this pull request, as an image and an editable source, adapted to the repository. Keep my working draft as it is."
- **Result obtained:**
  - `docs/diagrams/img/class-diagram.svg`: a vector image with 209 classes and 270 relations, arranged by Clean Architecture layer (automatic layout with the ELK library).
  - `docs/diagrams/src/class-diagram.puml`: a PlantUML copy of the same model, as the editable source. Its syntax was checked with PlantUML.
  - Both are generated from the team's draft model by a local export script. The script translates the labels to English and updates the package names to ADR-0002, with layer 1 split into `hexa_engine` and `hexa_variants`. The draft output was checked to stay byte-for-byte the same.
  - `README.md` embeds the SVG instead of the PNG placeholder.
  - Background: Claude drafted the first version of the diagram (v0, 7 November) from the statement and built the layout tooling. The team then reviewed it in seven rounds up to v2 (28 November).
- **Modifications made by the team:** The team decided every change across the review rounds. These came from the team, either from the course material or from its own review:
  - Adapters implement each port directly and use the library inside, as on the professor's whiteboard. Claude's extra technical ports (key-value store, HTTP client, asset bundle and sound driver) were removed, and storage ports became repositories.
  - No nullable types in public signatures: `Optional<T>` for normal absence and `Result<T, E>` for failures with a reason, and use cases return `Result` instead of throwing. `Promise<T>` follows the course notation.
  - Claude's proposal of State for the game session was accepted with changes: a single finished phase that keeps the outcome, the played time computed by the phases so that time in pause never counts, and the time passed to the domain as data.
  - Every class name must say what the class does: nine classes were renamed, and abstract classes do not take the `I` prefix.
  - Reductions: a DTO only when there is something to convert, no animations in the diagram, and one `SetPaused` use case instead of separate pause and resume.
  - An explicit Iterator (`IHexIterator`, with three traversals created by `HexBoard`), so the pattern is visible instead of relying on the language's `Iterable`.
- **Lessons learned / limitations found:** TODO(team): what did you learn while building and reviewing the diagram?
- **Related commits / PR:** [#7](https://github.com/hexablock-grupo2/hexablock-app/pull/7)

### 2026-12-01 — Class diagram source, generator and viewer in the repository; class diagram v3 (client)

- **Task / problem:** Act on a teammate's review of the class diagram. The repository had the diagram's image and a PlantUML copy, but not the model and generator they come from, so nobody else could rebuild them. The review also found that the statement's `IGameRules` was missing, and that `HighScoreProgressModel` would have to implement a level-unlocking method it does not need.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Review the teammate's findings report with me and separate what we already knew from what is new. Then make the English class model in the repository the single source of the diagram and archive my draft. Add the generator and the interactive viewer, where clicking a class highlights its relations, so every teammate can use it in the defense with nothing but Node. Add an `IGameRules` interface implemented by `GameRulesTemplate`, and split level unlocking out of `IProgressModel` so we get a second Interface Segregation example."
- **Result obtained:**
  - `docs/diagrams/src/class-model.mjs` (the source), `docs/diagrams/tools/` (generator with the ELK layout library, build script, viewer template, `elkjs` pinned), `docs/diagrams/viewer.html` and `docs/diagrams/README.md`. Run on the model as first published in this pull request, the generator reproduces the published SVG byte for byte, so source and image match.
  - Class diagram v3:
    - `IGameRules` added. `GameRulesTemplate` implements it, and `GameEngine` and `GameVariantFactory` depend on the interface.
    - `ILevelUnlockPolicy` split from `IProgressModel`. Only `LevelsProgressModel` implements it and only `GetLevelSelectionUseCase` uses it, so `HighScoreProgressModel` no longer carries a method it does not need.
    - Hexa Merge has no target tile.
- **Modifications made by the team:** The team chose to make the English model in the repository the only source and to archive the Spanish draft. Between two options for the progress model, it picked the interface split over giving `HighScoreProgressModel` an `isUnlocked` that always returns `true`, to have a second ISP example. Hexa Merge stays endless until the professor answers. Whether repositories may use storage libraries directly (the professor's whiteboard) or only through extra driver ports is still open, pending a question to the professor.
- **Lessons learned / limitations found:** TODO(team): what did you learn from the review, and which findings did you reject and why?
- **Related commits / PR:** [#7](https://github.com/hexablock-grupo2/hexablock-app/pull/7)

### 2026-12-01 — `hexa_common`: a package for the helpers every layer uses (client)

- **Task / problem:** `Optional` and `Result` lived in the domain package, `hexa_engine`, but they are not game concepts and every layer needs them. The Flutter app had to import the domain only to use them, and it had already written its own copy of `Result`.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "I am thinking of moving the generic helpers that many parts of the code use, such as `Optional` and `Result`, out of the domain into their own package, so it is clear that they are tools to meet the project's rules and not business concepts. Is this a sound way to solve the problem, what are its costs, and what should and should not go there?" Follow-up: "Yes, do it in the engine foundations pull request."
- **Result obtained:**
  - Analysis: only language-level helpers go in the new package. The engine's own generics (`HexBoard<TCell>`, `IGameRules`…) are game concepts and stay in the domain, and `AppError` stays in layer 2. A package with no dependencies that every layer uses works like the standard library, so it does not break the dependency rule.
  - `packages/hexa_common`: a pure Dart package with no dependencies, holding `Optional` and `Result` (moved from `hexa_engine` with their history), plus a README with the rule for what may go in it.
  - `hexa_engine` no longer exports the two types. Class diagram: `Optional` and `Result` move from layer 1 to a new bottom band, "Common helpers · used by every layer".
- **Modifications made by the team:** The idea of a separate package came from the team; Claude assessed it, proposed the name and limited its contents to helpers with no game concepts.
- **Lessons learned / limitations found:** TODO(team): what did you learn from this change?
- **Related commits / PR:** [#7](https://github.com/hexablock-grupo2/hexablock-app/pull/7)

### 2026-12-01 — Generic board, shapes, pieces and board traversals (client)

- **Task / problem:** Continue the domain layer with the single generic board that the four variants share, following the "board geometry and traversals" group of class diagram v3.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Continue the domain layer with the board, on top of the engine foundations branch. Implement the board geometry group of class diagram v3 with its signatures: the three axes, the board shape interface with the hexagon and figure shapes, lines, pieces, and `HexBoard<TCell>` with `cellAt` returning `Optional`. Make the Iterator pattern explicit: `IHexIterator` with axis-line, neighbour and ring traversals created by the board, so whoever walks the board only knows the interface. Keep the package pure Dart and leave tests out of this pull request."
- **Result obtained:**
  - `HexAxis`, `BoardShape` with `HexagonShape` and `FigureShape`, `HexLine` and `Piece` (rotation and placement), in `lib/src/geometry/`.
  - `HexBoard<TCell extends Object>`, which is immutable (`put` and `clear` return a new board) and takes `Optional` from `hexa_common` (the engine's only dependency), and the explicit Iterator: `IHexIterator<T>` with `AxisLineIterator`, `NeighborIterator` and `RingIterator`, in `lib/src/board/`. The concrete iterators are not exported.
  - The package README documents the new bounded generic and why the iterators stay private.
  - Format and analysis clean. The behaviour was checked with tests kept outside the repository, because the team decided to focus tests on the backend.
- **Modifications made by the team:** After review, the team decided that failures belong in the type: an iterator's `next()` answers an `Optional`, empty after the last element, instead of throwing. TODO(team): what else did you change after reviewing the code?
- **Lessons learned / limitations found:** TODO(team): what did you learn, or what did the AI get wrong or leave out?
- **Related commits / PR:** [#9](https://github.com/hexablock-grupo2/hexablock-app/pull/9)

### 2026-12-01 — Engine contracts: interfaces, the turn template and their value types (client)

- **Task / problem:** Before writing the engine's concrete classes, put all of its contracts in code, so the team can check the skeleton of the domain against the class diagram while it is still cheap to change.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Next pull request: only the engine's interfaces and abstract classes from class diagram v3, plus the small types their signatures need, with no implementations of the engine, the session or the variants. Follow the diagram's signatures, group the files like the diagram's groups, and explain each one so I can review the design before approving."
- **Result obtained:**
  - 15 interfaces: `IGameRules`, `IGameState`, `IScoringPolicy`, `IStarRating`, `IPieceSource`, `IMergeable`, `IUndoable`, `IRedoable`, `ITimed`, `IRandomSource`, `IRandomSeeded`, `IProgressModel`, `ILevelUnlockPolicy`, `IGameEventListener` and `ISessionPhase`.
  - The abstract class `GameRulesTemplate`, with the fixed turn order (validate → apply → resolve → evaluate) and `resolve` as a hook. The steps are `@protected` (package `meta`, the engine's only new dependency), like the `#` of the class diagram. A probe outside the repository showed the analyzer flags a call from outside the hierarchy, and that an override must repeat `@protected` to stay covered.
  - The value types their signatures need: `Score`, `GameOutcome`, `GameId`, `LevelId`, `LevelProgress`, `PlayerProgress`, `RejectionReason`, `StateChange`, `ResolvedTurn`, `GameEvent` (with the shared events `MoveWasRejected` and `GameOver`), `PlayStats` and `GameResult`.
  - The package README documents the new bounded generics. Format and analysis clean. The template was checked with a fake variant, in tests kept outside the repository.
- **Modifications made by the team:** The team asked for this pull request to contain only interfaces and abstract classes, so the skeleton could be reviewed before the implementations. The AI first left the template's steps public and documented; the team chose `@protected` instead. The AI then proposed exceptions when `undo`, `redo` or a piece source's `next` are called without checking first; the team chose to keep failures in the type (`Result` and `Optional`, marked `@useResult`) and decided that a finished game cannot be paused or resumed. TODO(team): what did you change after reviewing the code?
- **Lessons learned / limitations found:** TODO(team): what did you learn, or what did the AI get wrong or leave out?
- **Related commits / PR:** [#10](https://github.com/hexablock-grupo2/hexablock-app/pull/10)

### 2026-12-01 — Client design decisions and known issues documents (client)

- **Task / problem:** Give the whole team the same information before the code goes further. Until now, the client's design decisions and its known problems were spread over the design owner's private notes, the class diagram review rounds and a teammate's review report. The goal is two documents in the repository: the design decisions with their status, and the known issues with the open questions for the professor.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Before we continue with the code, put the decisions we have taken and the errors we know about into the repository, so everyone has the same information. First update, order and improve them into one coherent version written for my teammates. I will validate it before anything is pushed."
- **Result obtained:**
  - `docs/DESIGN_DECISIONS.md`: priorities, code structure, domain, application, cross-cutting concerns, adapters, the game rules the statement leaves open, design patterns, naming and process. Each decision has its reason, its statement section and its status. Earlier recommendations the team never confirmed are marked *Proposed*, not *Decided*.
  - `docs/KNOWN_ISSUES.md`: questions for the professor, disagreements between `feat/frontend` and the current design, gaps in class diagram v3, missing deliverables, and recently resolved issues, each with its severity, location and proposed fix.
  - `docs/README.md`: both documents added to the index.
- **Modifications made by the team:** After reviewing the drafts, the team:
  - rewrote the reason for D14: the team considers `Optional` and `Result` a better alternative to nullable types;
  - replaced two open questions with the professor's answers: the game is offered both as an APK and as a PWA, since he can play on another device, and the tests are asked for on the backend;
  - decided the Hexa Sort rule: when a stack reaches 10 tiles of the same colour, those 10 tiles are removed;
  - lowered the layers and extensibility diagrams to medium severity, because they are quick to do and will be drawn once the class diagram is final;
  - removed the client tests from the missing work;
  - after deciding to create `packages/hexa_common`, updated S1, D14, K-03 and K-04 to say that `Optional` and `Result` live there.
- **Lessons learned / limitations found:** TODO(team): what did you learn from putting the decisions in one place?
- **Related commits / PR:** [#8](https://github.com/hexablock-grupo2/hexablock-app/pull/8)

### 2026-12-02 — Generic engine and game session (client)

- **Task / problem:** Implement the heart of the single generic engine: the engine that plays one turn of any variant, and the game session that keeps a game over time (pause, time played, undo and redo, result), plus the abstract factory that builds each variant's family. It must follow class diagram v3 and the team's rule that failures a player can cause are part of the type.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Continue the domain layer with the engine and the game session, on top of the engine contracts: `GameEngine`, `GameSession` with its three phases, `MoveHistory` with the undo policy, `GameSnapshot`, `PlayedTurn`, `VariantCapabilities` and the abstract `GameVariantFactory`. Follow the signatures of class diagram v3 and keep failures a player can cause in `Result` or `Optional`. Check the behaviour with a fake variant in tests kept outside the repository, and write a report for me that explains the code simply and points out every place where it differs from the diagram, so I can correct it."
- **Result obtained:**
  - `GameEngine`: plays a turn with the rules, scores it, and notifies listeners of the turn's events, adding `GameOver` when the game ends and `MoveWasRejected` when the rules reject a move.
  - `GameSession` with the State pattern (`PlayingPhase`, `PausedPhase`, `FinishedPhase`): paused time never counts, and a finished game cannot be played, paused or resumed. Undo, redo and the stopwatch are offered only when the variant has them; undo and redo use snapshots kept by `MoveHistory` (Memento), limited by `UndoPolicy` (`UnlimitedUndo`, `LimitedUndo`): how many moves back and how many times per game. When the game ends the session keeps its `GameResult`, with stars from the variant's `IStarRating`.
  - `GameVariantFactory` (Abstract Factory): every session gets fresh rules, piece source and seeded randomness.
  - `SeededRandomSource`: the project's own generator (xorshift32, Marsaglia 2003), so the same seed gives the same numbers on the phone, on the web and with any Dart version. Its seed continues the sequence: `GameSession.seedToContinue()` is what "continue game" saves, so a continued game gets the same random numbers.
  - Format and analysis clean. Checked with 61 new tests on a fake variant, kept outside the repository, run both on the Dart VM and compiled to JavaScript.
- **Modifications made by the team:** After review, the team decided that undoing and redoing count as moves (a question for the professor is pending), and asked for the project's own seeded generator instead of Dart's `Random`, whose sequence may change between Dart versions. The team also decided that "continue game" saves the generator's seed, so closing and opening the app does not change the next piece, and that Hexa Merge allows one undo per game, saved with the game, so undo cannot be used to fish for a better tile. TODO(team): what else did you change after reviewing the code?
- **Lessons learned / limitations found:** TODO(team): what did you learn, or what did the AI get wrong or leave out?
- **Related commits / PR:** [#11](https://github.com/hexablock-grupo2/hexablock-app/pull/11)

### 2026-12-02 — Reusable piece sources, scoring bonus and progress models (client)

- **Task / problem:** Finish the generic engine's reusable implementations, so the variants only write what is their own: where pieces come from, a scoring variation and how a finished game becomes the player's progress.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Continue with the next pull request: the reusable implementations of class diagram v3 that the variants share, namely the random and fixed piece sources, the bonus multiplier scoring and the two progress models. Before starting, tell me how much of the domain layer is left. Follow the diagram, keep failures in the type, check the behaviour with tests kept outside the repository, and write me an easy report that points out where the code differs from the diagram."
- **Result obtained:**
  - `RandomPieceSource` (draws forever; repeating a candidate makes it more likely) and `FixedPieceSource` (a level's pieces, in order, once each).
  - `BonusMultiplierScoring`, a Decorator over any scoring policy.
  - `HighScoreProgressModel` (best score) and `LevelsProgressModel` (completed levels with the best score and stars of each; opens a level when the previous one is completed).
  - Format and analysis clean. Checked with 24 new tests kept outside the repository, run both on the Dart VM and compiled to JavaScript.
- **Modifications made by the team:** After review, the team decided that Hexa Sort keeps no stars, as the statement says, and that Hexa Merge's new tiles will follow the usual 2048 proportion (one 4 for every nine 2s), set in its factory. TODO(team): what else did you change after reviewing the code?
- **Lessons learned / limitations found:** TODO(team): what did you learn, or what did the AI get wrong or leave out?
- **Related commits / PR:** [#12](https://github.com/hexablock-grupo2/hexablock-app/pull/12)

### 2026-12-02 — Hexa Merge, the first variant, and the generic slider (client)

- **Task / problem:** Build the first variant as an instance of the generic engine, in the new `hexa_variants` package, and the generic slider it needs, so the team can check that a variant only writes what is its own.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Start Hexa Merge, the first variant, following class diagram v3 and the decisions already taken: an endless game with no victory, new tiles of 2 or 4 in the 2048 proportion, and one undo per game. Create the variants package next to the engine, put the generic slider in the engine, keep failures in the type, check everything with tests kept outside the repository, and write me an easy report that points out where the code differs from the diagram."
- **Result obtained:**
  - `hexa_variants`, a pure Dart package that depends on the engine, never the other way round, with one folder per variant.
  - In the engine: `MergeSlider<TCell extends IMergeable<TCell>>`, which slides and merges any mergeable cell (a cell merges at most once per slide, the pair closest to the edge first), with `SlideOutcome` and `CellMerge`.
  - Hexa Merge: `NumberTile`, `Slide`, `MergeState`, `MergeRules` (a slide must change the board; then a new tile appears; the game is lost when nothing can move), `MergeScoring` (sum of merges), the events `TileMerged` and `TileSpawned`, and `HexaMergeFactory` (radius 2, a 4 one time in ten, one undo per game).
  - Format and analysis clean. Checked with 24 new tests kept outside the repository (8 for the slider with a fake cell, 16 for Hexa Merge, including whole games played out with a seed), run both on the Dart VM and compiled to JavaScript.
- **Modifications made by the team:** TODO(team): what did you change after reviewing the code?
- **Lessons learned / limitations found:** TODO(team): what did you learn, or what did the AI get wrong or leave out?
- **Related commits / PR:** [#13](https://github.com/hexablock-grupo2/hexablock-app/pull/13)

### 2026-12-02 — Review fixes: Hexa Merge tray and one-hop repositories (client)

- **Task / problem:** Apply two changes requested in a team review: remove the "next tile" tray from Hexa Merge, and make layer 3 repositories use their library directly as the v0 class diagram says, dropping the IKeyValueStore port. Also fix in CLAUDE.md the rules to follow the statement and the v0 exactly.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Read the statement, the v0 diagram, the ADRs and CLAUDE.md and show me a short plan in simple Spanish: which files change and which part of the diagram or the statement supports each change; wait for approval. 1) Hexa Merge: remove the next tile tray, with data and no switch per variant. 2) One-hop repositories as the v0 says ('Repositorios (usan las librerías directamente)'): remove IKeyValueStore and its layer 4 wrapper; only the layer 3 repositories folder may import the libraries the diagram names; add a dependency only if the diagram names it. New rules for CLAUDE.md: follow the statement and the v0 exactly, ask when something is undefined or does not fit, update the ADR when something changes. At the end: analyze clean, all tests green, emulator screenshot of Hexa Merge, one commit per change, push only feat/frontend, and an AI usage draft." Follow-up answers: remove the tray even though the statement mockup shows it; only the rule and the ADRs for repositories, no real repository yet; keep gateways, tokens, level sources and audio forbidden; leave the additions documented in ADR-0004 as they are.
- **Result obtained:**
  - Before planning, the AI pointed out three conflicts:
    - the Merge mockup in the statement shows the tray, while the §1.4 text does not;
    - IKeyValueStore existed only in ADR-0002 and ADR-0003, never in code;
    - the v0 layers diagram still draws IKeyValueStore/IHttpClient/ISoundDriver ports, which disagrees with the v0 class diagram.
  - `91aacac`: Merge has no tray in its fake setup; the generic game screen hides the tray panel when there is nothing to place; taps on empty cells are rejected without a tray; the unused `nextTiles` tray kind and its text were removed; ADR-0004 updated.
  - `71902c4`: the architecture test allows `package:shared_preferences/` only under `lib/adapters/repositories/` (3 new tests); ADR-0002 rule rewritten, ADR-0003 deviation D6 withdrawn, CLAUDE.md rule 1 adjusted. No dependency was added.
  - `050b3e9`: three new working rules in CLAUDE.md.
  - Verified with `flutter analyze` (no issues), `flutter test` (135 passing), and on the Android emulator (Hexa Merge without the tray, new tile appearing by itself after a swipe).
- **Modifications made by the team:** Changes were made to Hexa Merge; it was decided not to implement a real repository yet, and to leave the HTTP gateways, token storage, level sources and audio until they are implemented.
- **Lessons learned / limitations found:** The v0 class diagram was followed.
- **Related commits / PR:** `91aacac`, `71902c4`, `050b3e9` (branch `feat/frontend`, pushed; PR pending).

### 2026-12-03 — Hexa Lines (client)

- **Task / problem:** Build the second variant, Hexa Lines, as another instance of the generic engine, and the colours shared by the variants.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Continue with Hexa Lines, following class diagram v3, the statement (§1.1) and the decisions already taken: a tray that shrinks as pieces are placed, all full lines on the three axes cleared at once, an endless game, and the team's scoring formula. Keep failures in the type, check everything with tests kept outside the repository, and write me an easy report that points out where the code differs from the diagram."
- **Result obtained:**
  - `TileColor`, the project's colours, in the variants package (only Lines and Sort use colours).
  - Hexa Lines: `ColoredPiece`, `PlacePiece`, `LinesState`, `LinesRules` (fits on free cells, removes every full line at once, new tray when empty, lost when nothing fits), `LinesScoring` (placed cells plus cleared cells × 10 × combo and streak multiplier), the events `PiecePlaced` and `LineCleared`, and `HexaLinesFactory` (radius 4 and a catalog of 16 shapes of 1 to 5 cells in every colour).
  - Format and analysis clean. Checked with 22 new tests kept outside the repository, including whole games played out with a seed, run both on the Dart VM and compiled to JavaScript.
- **Modifications made by the team:** TODO(team): what did you change after reviewing the code?
- **Lessons learned / limitations found:** TODO(team): what did you learn, or what did the AI get wrong or leave out?
- **Related commits / PR:** [#14](https://github.com/hexablock-grupo2/hexablock-app/pull/14)

### 2026-12-03 — Hexa Sort (client)

- **Task / problem:** Build the third variant, Hexa Sort, the first one with levels, as another instance of the generic engine.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Continue with Hexa Sort, following class diagram v3, the statement (§1.3) and the team's decisions: ten chips of one colour leave the board and count as a goal, and chips move towards the stack with the most of that colour. Build its levels with a builder that checks the data, keep failures in the type, check everything with tests kept outside the repository, and write me an easy report that points out where the code differs from the diagram."
- **Result obtained:**
  - Hexa Sort: `ColorStack`, `PlaceStack`, `SortState`, `SortRules` (place on an empty cell; the cascade; ten chips complete a goal; won when the goals are met, lost when the board is full), `SortScoring` (a point per moved chip and 50 per completed stack), `SortStackSource`, the events `StackMerged` and `StackCompleted`, `SortLevel` with `SortLevelBuilder` (Builder, answers `Result<SortLevel, InvalidLevel>`), and `HexaSortFactory`.
  - `InvalidLevel`, shared by the variants with levels.
  - In the engine: `HexBoard.cells()`, a fourth traversal over every cell (Iterator), and `RandomEmptyCellPicker`, which picks a random empty cell for any variant that adds pieces by itself. Hexa Merge, Hexa Lines and Hexa Sort now walk the board with its iterators directly, stopping as soon as they know the answer.
  - Format and analysis clean. Checked with 27 new tests (23 for Hexa Sort, 4 for the new traversal and the picker) kept outside the repository, including whole games played out with a seed, run both on the Dart VM and compiled to JavaScript.
- **Modifications made by the team:** After review, the team noticed that a shared helper turned the board's iterators into lists, hiding the Iterator pattern, and asked to walk the board with the iterators directly; it also asked to move the choice of a random empty cell from Hexa Merge to the engine, so a future variant can reuse it. The team confirmed the cascade towards the stack with the most chips and the Sort scoring. TODO(team): what else did you change after reviewing the code?
- **Lessons learned / limitations found:** TODO(team): what did you learn, or what did the AI get wrong or leave out?
- **Related commits / PR:** [#15](https://github.com/hexablock-grupo2/hexablock-app/pull/15)

### 2026-12-03 — Hexa Fit, the last variant (client)

- **Task / problem:** Build the fourth and last variant, Hexa Fit, as another instance of the generic engine, which completes the domain layer.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Continue with Hexa Fit, following class diagram v3 and the statement (§1.2): levels with a figure and a fixed set of pieces, placing, removing and turning pieces, victory when the figure is covered, no defeat, unlimited undo and redo, and stars for few moves and little time. Ask me before deciding anything the diagram and the statement leave open. Keep failures in the type, check everything with tests kept outside the repository, and write me an easy report that points out where the code differs from the diagram."
- **Result obtained:**
  - Hexa Fit: `PieceId`, `FitPiece` (turning it answers the same piece with its shape turned), `RotationDirection`, `FitMove` with `PlaceFitPiece`, `RemoveFitPiece` and `RotateFitPiece`, `FitState` (the figure and the pieces as they are turned now), `FitRules` (a piece fits only inside the figure on free cells; it is turned only while off the figure; won when the figure is covered; no defeat), `FitStarRating` (one star for finishing, one for few moves, one for little time), the events `FitPiecePlaced` and `FitPieceRemoved`, `FitLevel` with `FitLevelBuilder` (Builder, answers `Result<FitLevel, InvalidLevel>`), `StarThresholds` and `HexaFitFactory` (unlimited undo, redo, a stopwatch and no scoring policy).
  - In the engine: points became optional, like stars. A factory gives a scoring policy only if its variant gives points, and the score of a game, of a level and the best score are an `Optional<Score>`, so "no points" is never written as zero.
  - Format and analysis clean. Checked with 30 new tests kept outside the repository (25 for Hexa Fit, 5 for optional points), including whole games with turns, undo, redo and a pause, run both on the Dart VM and compiled to JavaScript.
- **Modifications made by the team:** The team decided that Hexa Fit gives no points, only stars. A first version had a `FitScoring` that always answered zero; the team saw that zero then meant two things ("no points" and "scored nothing"), which the screens and the progress could not tell apart, so points became optional in the engine and `FitScoring` was removed. It first decided that turning a piece would not be a move; after reviewing the code it changed this, because the statement lists turning among the moves of Hexa Fit, and because it did not want the turn kept as a bare number: a turned piece is now kept in the game state like any other piece. It also dropped the record of where each piece was placed, since the board already knows which piece covers each cell. TODO(team): what else did you change after reviewing the code?
- **Lessons learned / limitations found:** TODO(team): what did you learn, or what did the AI get wrong or leave out?
- **Related commits / PR:** [#16](https://github.com/hexablock-grupo2/hexablock-app/pull/16)

### 2026-12-03 — Class diagram v4 and the `IBoardShape` interface (client)

- **Task / problem:** With the whole domain layer coded, bring the class diagram back in line with the code: apply the observations collected while coding pull requests #7 to #16, and show only the four Clean Architecture layers.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "The domain layer is done: update the class diagram with every observation we collected while coding it. Remove the extra band for the common helpers, because a Clean Architecture diagram must show only its four layers; the professor said in class that utility generics such as `Optional` and `Result` need not be drawn. Check that the diagram and the code match in both directions, and tell me which choices you made while drawing it."
- **Result obtained:**
  - Class diagram v4, with the observations applied: traversals and undo that answer `Optional` and `Result` instead of throwing; the seed saved to continue a game; one undo per game in Hexa Merge; optional points, like stars; Hexa Fit with turning as a move; and the new classes `CellIterator`, `RandomEmptyCellPicker`, `SlideOutcome`, `CellMerge` and `RotationDirection`. The layer 3 data that saves and shows a game follows (seed, undos, optional score).
  - Only the four layers: the "Common helpers" band is gone, and `Optional` and `Result` appear only in signatures.
  - The diagram and the code match in both directions: the 113 domain classes of the diagram exist in the code, and no public class of the code is missing from the diagram. A layout with fewer crossings (about 424 instead of 458) and a narrower picture.
  - `BoardShape` renamed to `IBoardShape`, following the project's convention for interfaces. No behaviour changes.
- **Modifications made by the team:** The team decided not to draw utility generics, following the professor, and to rename `BoardShape` to `IBoardShape` in this pull request instead of a separate one. TODO(team): what else did you change after reviewing the diagram?
- **Lessons learned / limitations found:** TODO(team): what did you learn, or what did the AI get wrong or leave out?
- **Related commits / PR:** [#17](https://github.com/hexablock-grupo2/hexablock-app/pull/17)

### 2026-12-03 — Layer 2 contracts: ports, commands and responses (client)

- **Task / problem:** Start layer 2 (Use Cases) in a new pure Dart package, with everything the use cases need before any of them is written: the error type, the input and output ports, the commands and queries, and the responses.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Build layer 2 of the client as a new pure Dart package that depends only on the engine: generic use cases that never name a variant, ports for everything outside (storage, network, sound, time, logs), and failures in the type (`Result` for errors, `Optional` for a normal absence, no nullable types). Use cases must return immutable values, never the game session or the progress. Before writing code, propose who records the result when a game ends, since today the game screen decides it. Split the work into three pull requests, starting with the contracts, and log every difference with the class diagram instead of changing it."
- **Result obtained:**
  - New package `hexa_application`: `AppError`; the two input ports, `ICommandService<TCommand, TResponse>` and `IQueryService<TQuery, TResult>`; twelve output ports (game session, factory provider, progress, levels, settings, auth tokens, remote progress, leaderboards, auth, audio, clock and logger); fifteen commands and queries; and the responses `ActiveGameResponse`, `LevelSlot`, `LeaderboardEntry` and `AuthTokens`, plus `LevelRef` and `UserSettings`.
  - The game commands answer with the game as it is after the command, including its result when that command ended it. Having no saved game is an empty `Optional`, not an error.
  - Format and analysis clean, and an import check that allows only the engine, the common helpers and `meta`. Checked with 8 tests kept outside the repository, together with in-memory fakes of the twelve output ports that the next pull requests reuse, run both on the Dart VM and compiled to JavaScript.
- **Modifications made by the team:** The team decided that the move that ends a game records the result itself, through a step shared by playing and redoing, instead of the game screen calling a separate use case; that step will also delete the saved game, after recording. Because the finished game is then gone, the team decided that the game commands answer with the game, so the screen still gets the final board and the result. It also asked for the sound effects and the music to be muted separately, as the settings screen already offers. TODO(team): what else did you change after reviewing the code?
- **Lessons learned / limitations found:** TODO(team): what did you learn, or what did the AI get wrong or leave out?
- **Related commits / PR:** TODO (PR number once opened)

### 2026-12-03 — Layer 2 game use cases (client)

- **Task / problem:** Write the use cases that play a game (start, move, undo, redo, pause and the active game) once for the four variants, and record a finished game in the progress without leaving that decision to the game screen.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Write the six game use cases on top of the layer 2 contracts. They must be generic, never name a variant, take the time from the clock port and answer with the game as immutable values. When a move ends the game, record the result in the progress first and only then delete the saved game, through an internal step that no screen can call. A restored game starts paused. Test them with real games of a fake variant, a fixed clock and a fixed seed, and report every difference with the class diagram."
- **Result obtained:**
  - `FinishedGameRecorder`: saves a game that goes on; for a finished game, records the result with the variant's progress model and then deletes the saved game. If recording fails, nothing is deleted and sending the same move again retries it.
  - `StartGameUseCase` (seed taken from the clock), `ApplyMoveUseCase`, `UndoMoveUseCase`, `RedoMoveUseCase`, `SetPausedUseCase` and `GetActiveGameUseCase`. A request the game refuses fails with the engine's reason as the error code; without a saved game, every game command fails with `no-active-game`.
  - Format and analysis clean, and the dependency checks pass. Checked with 18 new tests kept outside the repository (26 in total), with a fake repository that keeps the game in memory and can simulate reopening the app, run both on the Dart VM and compiled to JavaScript.
- **Modifications made by the team:** The team chose an internal step over a use case calling another one, so the order "record, then delete" is written once and no screen can trigger it. On review, the team pointed out that redoing can never end a game (a finished game cannot be undone), so redo no longer goes through that step; and that a failed recording needed a way to recover, so the same move now retries it. It also asked for one error code meaning "the device could not save", so every screen can warn the player to free some space and retry. TODO(team): what else did you change after reviewing the code?
- **Lessons learned / limitations found:** TODO(team): what did you learn, or what did the AI get wrong or leave out?
- **Related commits / PR:** TODO (PR number once opened)

### 2026-12-08 — Layer 2 progress, account and settings use cases (client)

- **Task / problem:** Write the remaining use cases of layer 2: syncing progress and leaderboards, reading the leaderboard and the level selection, logging in, registering, and the player's settings, which completes the layer.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Write the progress, leaderboard, level, account and settings use cases on top of the layer 2 contracts, following the class diagram. Keep them generic, put every failure in the type, and never lose progress: merge the device and the account keeping the best of both, and save on the device first. Sound effects and music are muted separately. Test them with in-memory fakes and report every difference with the class diagram."
- **Result obtained:**
  - `SyncProgressUseCase` (merges the device and the account, keeping the best of both, and saves on the device before sending), `SyncLeaderboardUseCase`, `GetLeaderboardUseCase` and `GetLevelSelectionUseCase` (downloads new levels when it can, then lists them in play order with the variant's unlock policy).
  - `LoginUseCase`, `RegisterUserUseCase`, `ChangeLanguageUseCase`, `SetSoundMutedUseCase` and `SetMusicMutedUseCase` (save the setting first, then apply it), plus `GetUserSettingsUseCase`, so the settings screen can show the current values.
  - Format and analysis clean, and the dependency checks pass. Checked with 17 new tests kept outside the repository (46 in total), run both on the Dart VM and compiled to JavaScript. A missing piece for the next layer was found and logged: the player's progress cannot list its levels, so it cannot be saved or sent whole yet.
- **Modifications made by the team:** The team decided that sound effects and music are muted separately, as the settings screen already offers. TODO(team): what else did you change after reviewing the code?
- **Lessons learned / limitations found:** TODO(team): what did you learn, or what did the AI get wrong or leave out?
- **Related commits / PR:** TODO (PR number once opened)

### 2026-12-08 — Layer 3 aspects: logging and error handling (client)

- **Task / problem:** Start layer 3 (Interface Adapters) as its own package, and decide which cross-cutting concerns the client really needs as aspects over the generic use cases.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Before writing layer 3, re-read the statement's AOP section, chapters 9 and 10 of Seemann and van Deursen, and the class books, and check each of the five backend aspects against the client's 16 use cases: keep only those that do a real job on the device. Implement them as generic decorators over the two input ports, with the same names and shape as the backend, in a new layer 3 package whose pubspec is the dependency rule of the layer. Test them outside the repository and report every difference with the class diagram."
- **Result obtained:**
  - New package `packages/hexa_adapters` (pure Dart for now), with its README.
  - `LoggingDecorator` (input, output and duration of any use case; with `ActiveGameLogFormatter`, the board after each move, for any variant) and `ErrorHandlingDecorator` (an unexpected exception becomes an `AppError` and is logged; a network failure is retried only where repeating is safe). Each one implements both input ports.
  - `AdapterErrors`: the `network-unavailable` and `unexpected` failures.
  - Format and analysis clean, and the dependency checks pass. Checked with 14 tests kept outside the repository, run both on the Dart VM and compiled to JavaScript.
- **Modifications made by the team:** The team first chose the same five aspects as the backend, then, after reviewing the sources with the AI, kept two in the client: the duration in the log covers metrics, a gateway without a token already refuses to send, and the leaderboard cache pays off on the server. The team also decided that the whole of layer 3 lives in its own package. Reviewing the code, the team rejected a private `Object?` in the logging decorator, replaced with `Optional` as in the rest of the project, and found the half-second wait between retries too short for a phone to recover its connection, so it is now two seconds.
- **Lessons learned / limitations found:** TODO(team): what did you learn, or what did the AI get wrong or leave out?
- **Related commits / PR:** #21

### 2026-12-09 — Layer 3 storage: saving progress, settings, games and tokens (client)

- **Task / problem:** Keep the player's progress, the settings, the game in progress and the login tokens on the device, with one implementation for the four variants.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Implement the storage adapters of layer 3 following the class diagram: keep the repositories in this layer but free of Flutter, behind a small storage interface that layer 4 implements, answer every failure in the type, and make sure that a game continued after closing the app goes on exactly as if it had never been closed, for the four variants, with no condition on the variant. Test outside the repository and report every difference with the class diagram."
- **Result obtained:**
  - `LocalProgressRepository`, `LocalSettingsRepository`, `LocalGameSessionRepository` (generic) and `SecureAuthTokenRepository`, which save through `IKeyValueStore` (the tokens, only through `ISecureKeyValueStore`). The layer stays pure Dart and the CI does not change.
  - `IStateSerializer` with one serializer per variant, `ProgressDto` (the same JSON as the backend) and `SavedGameDto`.
  - In the engine, `PlayerProgress.levels()` and `GameSession.levelId()`, without which neither the progress nor a game played in levels could be saved.
  - Format and analysis clean. Checked with 45 tests kept outside the repository, run both on the Dart VM and compiled to JavaScript; for each variant, one plays a game, closes and reopens the app, and compares every following move with the game that was never closed. Deliberate faults put in the code (dropping the seed, the undos, the played time or the level) make the tests fail; one fault that they first missed, the streak of Hexa Lines, led to a new test.
- **Modifications made by the team:** In the first version, as in the class diagram, the repositories used `shared_preferences` and `flutter_secure_storage` directly, which tied layer 3 to Flutter and made a new CI job necessary. The team rejected it, because the dependency of layer 3 pointed outwards, to a concrete class of layer 4 (Dependency Rule and Dependency Inversion), and the interface was added. Asking about the risk of saving the tokens unencrypted by mistake, the team also chose to have the compiler prevent it, with a separate type for the secure store. The team also decided that the progress lists its levels only to save or send it.
- **Lessons learned / limitations found:** TODO(team): what did you learn, or what did the AI get wrong or leave out?
- **Related commits / PR:** #22

### 2026-12-09 — Points for every game, and stars from the points (engine and Hexa Fit)

- **Task / problem:** Hexa Fit gave stars but no points, so its leaderboard could only rank by stars, at most three per level, and almost every player would tie. Points were also optional in the whole engine only because of it.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Instead of telling games with points from games with stars, give every game points and let the games with stars turn their points into stars. Tell me first how much would change in each layer, keeping SOLID and using the design patterns that really apply. Do not change the level files or when each star is earned, and test it outside the repository."
- **Result obtained:**
  - `FitScoring`, the points of a finished level (Strategy), and `ScoreStarRating` in the engine, which turns points into stars for any variant (Strategy). `HexaFitFactory` picks both (Abstract Factory). `FitStarRating` is gone.
  - In the engine, the scoring policy is no longer optional and neither are the points of a game. A policy now receives how the game was played (`PlayStats`) and the end of the game as an event, which Hexa Fit needs. Layer 2 does not change.
  - The formula, with an example, in `docs/SCORING.md`.
  - Format and analysis clean. Checked with 343 tests kept outside the repository, run both on the Dart VM and compiled to JavaScript; one of them checks, for 2420 combinations of moves and time, that the stars are exactly the ones the old rule gave.
- **Modifications made by the team:** The idea is the team's: the AI had proposed to keep the stars apart and make both values optional in the leaderboard. It reverses a decision of 3 December (Hexa Fit without points), taken because a constant zero was misleading; that reason is gone now that its points are real. The team also decided that a double-points event should give more stars too. TODO(team): what else did you change after reviewing the code?
- **Lessons learned / limitations found:** TODO(team): what did you learn, or what did the AI get wrong or leave out?
- **Related commits / PR:** #22

### 2026-12-10 — Platform drivers: storage, sound, assets, configuration and Android backups (client)

- **Task / problem:** Layer 3 only has interfaces for what needs the device or a plugin (key-value storage, secure storage, the sound player, the asset reader). Write the layer 4 classes that implement them with Flutter plugins, thin and without business logic, so the app can really save, load and play sound on a phone, and so that an Android phone does not back up the login tokens.
- **Tool and model:** Claude Code. Orchestrator: Claude Opus 5.5 (`claude-opus-5-5`). Developer sub-agent: Claude Sonnet 5.5 (`claude-sonnet-5-5`), effort high. Quality-control sub-agent: Claude Sonnet 5.5, effort high.
- **Prompt (literal or faithful paraphrase):**
  - Owner, literal: "Can you read the hexablock app implementation instructions and proceed? Keep in mind that it hasnt been merged to main yet but feel free to ask the other session about it. Use /orchestrate if needed and at the end /ai-usage-entry". Later, while leaving: "Ill have to leave for a while so do either take simple decisions and if they are very important have them in a batch for me when i return. Finally, do all non-blocking work that you can and put the summary in the html file." Later: "keep going and keep the progress page updated". When the target was clarified: "The app will run on a android phone".
  - Requirement that the session log records as the owner's rule, relayed by another session and not found as a message of this session (so not a literal prompt): sound has to work, in every variant.
  - AI-written brief (the orchestrator's instruction to the developer sub-agent, paraphrased from the session log, not the owner's prompt): implement the layer 4 drivers behind the layer 3 interfaces on top of the already merged layer 3 code; plugins only in `lib/`, never in `packages/`; failures follow each port's contract and nothing is thrown out of a store; HTTPS only for the API address; test the real audio backend against a fake of the plugin's platform channels, with no new test dependency.
- **Result obtained:**
  - `lib/frameworks/platform/`: `PreferencesKeyValueStore` (`shared_preferences`) and `SecureStorageKeyValueStore` (`flutter_secure_storage`, `resetOnError: true`), which answer `unreadable-data` when a read fails and `storage-unavailable` when a write fails; `BundleAssetReader` over `rootBundle` and the asset manifest (lists only the files directly inside a folder); `AppConfig.fromEnvironment()`, which reads `--dart-define=API_BASE_URL`, accepts only an absolute `https` address (plain `http` only in debug builds) and otherwise means offline, with `hasInvalidUrl` so the composition root can log why; `SystemClock`; `ConsoleLogger` (prints with `debugPrint`, logs a failure by its code only, never the server's message); `ViewModelNotifier` (the layer 4 bridge from `IObservable` to `ChangeNotifier`, ADR-0004).
  - Sound: `PluginSoundPlayer` maps a sound id to a bundled file and `AudioplayersBackend` plays it. One `AudioPool` per effect (so the same effect can overlap itself), the music on its own looping player with its own volume, effects that do not take audio focus (an effect never pauses the music), and an `AudioCache` with an empty prefix (the default `assets/` prefix would look for `assets/assets/...`). `stop()` stops the loop and disposes the pools, and a generation counter makes a sound that was still loading when `stop()` came not play. `AudioLifecycleObserver` pauses the music when the app is hidden and resumes it, without ever changing the mute of the facade, so music that was muted stays silent. Device failures are thrown from here, because the layer 3 `AudioFacade` is the one place that swallows them.
  - Android: `minSdk` 24 (needed by `flutter_secure_storage`), backup rules that exclude every file of the secure storage from the full backup, the cloud backup and the device transfer (the Keystore key is never restored), cleartext traffic stays off.
  - Dependencies added to `pubspec.yaml`: `shared_preferences`, `flutter_secure_storage`, `audioplayers` and `http`, plus the four asset folders (they are not recursive, so each is listed).
  - Tests, in `test/frameworks/platform/`, 118 app tests at the end of this unit: both stores pass one shared contract; `AppConfig` for each address case; `BundleAssetReader` with a fake bundle; a test that every sound id declared by the four variant modules resolves to a bundled file and that all 25 level files are found and parsed through the asset reader; the real `AudioplayersBackend` against a fake of the plugin's platform channels (loop mode, volume, focus, `stop()` while loading, pause and resume); `PluginSoundPlayer` together with `AudioFacade` (mute, unmute, a failing device never throws, hidden-app cases); `AudioLifecycleObserver`; `ConsoleLogger`.
  - Audit by an independent read-only quality-control sub-agent: PASS with no blocker, 4 majors and 11 minors. The majors were sent back and fixed: the music kept playing in the background, a race between muting and a sound that was loading, the backup exclusions, and tests of the real backend. The re-audit passed with one code fix left (the music stayed silent after a failed resume), which was fixed afterwards.
  - Later fixes found while wiring the app, in this PR: the music player no longer asks for a frame on every frame (see the composition root entry), and the sounds are copied to the same folder at every start.
  - Not verified: nothing ran on a real phone. The Android SDK was not available in the working environment and CI does not keep the APK, so what the plugins really do on a device (sound audible, overlapping effects, mute stopping the music, settings and tokens surviving a restart) is still to be checked by hand.
- **Modifications made by the team:** TODO(team): which drivers did you read or run, and what did you change or reject (for example the HTTPS-only rule or the backup exclusions)?
- **Lessons learned / limitations found:** TODO(team): what did you learn about the difference between what the tests can prove (a fake of the plugin's channels) and what only a phone proves, or what did the AI get wrong or leave out?
- **Related commits / PR:** [#40](https://github.com/hexablock-grupo2/hexablock-app/pull/40) (the commits below are in that PR; hashes are not given because a rebase merge changes them):
  - `build(deps): add the platform plugins and list the asset folders`
  - `feat(data): add the key-value stores on preferences and secure storage`
  - `feat(data): add the asset reader, app config, clock, logger and notifier`
  - `feat(audio): add the sound player on audioplayers`
  - `build(repo): set minSdk 24 and keep the secure storage out of backups`
  - `fix(audio): do not let a sound that is still loading outlive a stop`
  - `feat(audio): hold the music while the app is hidden`
  - `fix(data): exclude every secure storage file from backups`
  - `feat(data): accept only https for the API URL and say why the app is offline`
  - `fix(data): print the log with debugPrint and never write server text`
  - `fix(audio): retry the music resume after a failed resume`

### 2026-12-10 — Generic game screens, rendering and navigation, with two audit rounds (client)

- **Task / problem:** Build the layer 4 screens on the real view models of layer 3: home, level selection, game, pause menu, result, settings, login and register, and leaderboard. One board painter and one game screen must serve the four variants, with no screen asking which variant it shows, in Spanish and English, and usable on a small phone and with the phone sideways.
- **Tool and model:** Claude Code. Orchestrator: Claude Opus 5.5 (`claude-opus-5-5`). Developer sub-agent (screens and both fix rounds): Claude Sonnet 5.5 (`claude-sonnet-5-5`), effort high. Quality-control sub-agent (the audits and the final one): Claude Sonnet 5.5, effort high.
- **Prompt (literal or faithful paraphrase):**
  - Owner, literal: "keep going and keep the progress page updated" and "The app will run on a android phone" (the second made the Android phone the first target, with web optional and iOS out of scope).
  - Requirements that the session log records as relayed by another session (the one that merges PRs), not found as messages of this session, so not literal owner prompts; the first is recorded there as the owner's requirement, the other two are requirements of the orchestrator's plan: a Hexa Fit piece must turn in both directions, with a rotate control for each direction and a widget test for each; the settings screen offers "reset progress on this device" for every game of the catalog; the hint texts of each game must come from the variant data, not from a mapping from game id to text key in the generic screens.
  - AI-written brief (the orchestrator's instruction to the developer sub-agent, paraphrased from the session log and the PR draft, not the owner's prompt): port from the archived `feat/frontend` branch only what fits the real view models (no fakes, no layer 3 code, no ADRs); screens take their view models and the catalog by constructor; no screen names a game; add an architecture test that only `lib/main.dart` and the composition root may import a variant.
- **Result obtained:**
  - Rendering, in `lib/frameworks/rendering/`: `HexLayout` (pointy-top, fits the bounding box so the biggest Hexa Fit figure stays inside the board), `HexBoardPainter`, `CellPalette`, `CellMarks` (a small mark per colour token so that colour is not the only cue) and the swipe angle from the velocity (0 = east, clockwise).
  - Texts, in `lib/frameworks/l10n/`: the Spanish and English ARB files rewritten; `keyed_texts.dart` for variant titles, hints, HUD values, tray titles and messages (a HUD value is a text key, so a new value is a new translation, not new code); `error_texts.dart`, a map from error code to text, so the raw message of the server is never shown.
  - Screens, in `lib/frameworks/presentation/`: home (one card per game of the catalog; Continue, or Start new when the save cannot be read), level selection (locked levels; stars only when the variant data says so), game (board view with tap, drop of a tray piece and swipe; tray with clockwise and counterclockwise buttons for pieces that turn; HUD; undo and redo only when the descriptor allows them; pause when the app is hidden or the screen is left; a restored game opens on the pause menu), pause menu, result (next level, retry, new game, home), settings (language Automatic, Spanish or English; sound and music mute; reset progress per game with confirmation; offline note), login and register (field errors from the form rules) and leaderboard (points or stars from the variant data).
  - Navigation, in `lib/frameworks/navigation/`: `AppDependencies`, `AppNavigator` and `HexaBlockRoot`; confirmation before a new game replaces a saved one; the home refreshes when the player comes back; with no server the leaderboard and account entries are hidden.
  - `test/architecture/app_dependency_rule_test.dart`: only `lib/main.dart` and `lib/frameworks/di/` may import `hexa_variants` or a variant module, and no other file may name a game id.
  - Small changes in layer 3 (`packages/hexa_adapters`) that the audits required: the tray selection is kept when the selected piece is turned; a second pause during a pause no longer runs twice; a stale pause request no longer carries over to the next game; `BoardView.cellsCanStack` and `ICellViewMapper.cellsCanStack` (a board says that its cells can stack, from the cell mapper of the variant).
  - Tests: 273 app tests when the unit was first finished, 376 after the first fix round and 407 app tests plus 686 `hexa_adapters` tests after the second (the figures at the end of that unit). They include one test per rotate button, one move per gesture type, the end of a game, loading, error and empty states, both languages, no overflow at 360x640, and touch targets of at least 48 dp.
  - First audit (independent read-only quality-control sub-agent): no blocker, 6 majors and several minors, all fixed. The majors: undo and redo were not disabled while the game was paused or finished; turning the selected tray piece lost the selection; a refused move did not say why (now one text per reason code of the four games, in both languages); the level list was not reloaded when shown again after a win; the game did not fit 360x640, 640x360 or 200% text; colour was the only cue.
  - Second audit: FAIL with no blocker and 2 majors, sent back and fixed. A double tap a moment apart opened two screens (each pushed screen now checks that its route is the current one before acting). In landscape the tray beside the board dragged its pieces the wrong way (pieces are now dragged sideways and wrap in rows). The same round also fixed: hiding the app while a game loads leaves it paused once loaded; the saved game error check compares the error code and not the whole error; the board does not change size when the first pile appears; a tap on the top chip of a tall Sort pile picks that pile; a pause asked for during the closing pause of a move no longer makes the next game start paused; the navigator disposes each game view model when the last screen that uses it is gone.
  - Final audit: PASS, with two minors accepted (a game may open paused if the app was hidden while it loaded; a comment about the portrait tray scroll).
  - Known limits, written in the PR: only the top chip of a pile has a mark; the drag preview shows the cells but not whether the drop is valid; the result view models are not disposed by the navigator; nothing has been tried on a real phone (drag and drop feel, swipe feel, screen readers, the look on a small phone).
- **Modifications made by the team:** TODO(team): which screens did you open and play on a device or emulator, and what did you change or send back (for example the rotate buttons, the refusal texts or the landscape layout)?
- **Lessons learned / limitations found:** TODO(team): what did you learn from two audit rounds finding problems that the first tests did not (a double tap, the tray in landscape), or what did the AI get wrong or leave out?
- **Related commits / PR:** [#40](https://github.com/hexablock-grupo2/hexablock-app/pull/40) (subjects only, because a rebase merge changes the hashes):
  - Rendering, texts and screens: `feat(ui): add the generic board painter, hex layout and observed builder`; `feat(i18n): add the screen texts in spanish and english with key lookups`; `feat(ui): add the home screen with one card per game of the catalog`; `feat(ui): add the level selection screen with locked levels and stars`; `feat(ui): add the pause menu screen`; `feat(ui): add the generic game screen with board, tray and hud`; `feat(ui): add the result screen with next level and retry`; `feat(ui): add the settings screen with language, mute and reset progress`; `feat(auth): add the login and register screen with translated errors`; `feat(leaderboard): add the leaderboard screen with points and stars`; `feat(ui): add the navigation between screens and the app root`; `test(ui): guard the app against variant imports and game id checks`.
  - First audit round: `fix(ui): disable undo and redo while the game is paused or finished`; `fix(ui): keep the tray selection when the selected piece is turned`; `fix(i18n): say why the game refused a move, in spanish and english`; `fix(ui): reload the level list when it is shown again`; `fix(ui): keep the game usable on small and landscape screens`; `feat(ui): draw a mark per colour and keep tall piles inside the board`; `fix(ui): give the empty cell border a 3:1 contrast`; `feat(ui): preview the cells of a dragged piece and describe the board`; `fix(ui): pause the game once when the app hides and then pauses`; `fix(ui): handle failures of the game screen and the saved game error`; `fix(ui): open one screen on a double tap and ignore dialogs`; `fix(i18n): use plurals for stars in spanish and english`; `test(ui): check the tray title and the draggable count apart`; `chore(ui): remove an unused import from the board view`.
  - Second audit round: `fix(ui): act on a screen only while it is the one on top`; `fix(ui): drag tray pieces sideways when the tray is beside the board`; `fix(ui): pause a game that was hidden while it loaded, compare codes`; `feat(ui): let a board say that its cells can stack`; `fix(ui): keep the board size and tap what is drawn on a pile board`; `fix(ui): do not carry a pause over to the next game`; `fix(ui): keep the old level list when a reload fails`; `fix(ui): dispose a game view model when no screen uses it`; `test(hexa-sort): build the board mapper as a constant in its test`; `test(ui): keep the fake game usable after the navigator disposes it`.

### 2026-12-10 — Settling open design decisions, with ADR-0001 to 0005 kept as Proposed (client)

- **Task / problem:** The five ADRs and several rows of `docs/DESIGN_DECISIONS.md` were still marked Proposed, although the code that they describe already existed. The owner asked the AI to recommend decisions for the open points and to take the clear ones itself (literal prompt below).
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`), the orchestrator. No sub-agent is recorded for this change; the log does not say whether the orchestrator or an agent made the edit.
- **Prompt (literal or faithful paraphrase):** Owner, literal: "Can you recommend decisions for all those things and if theyre a clear answer take them yourself please. Update the html once done". This is the owner's own prompt; the "things" are the batch of open decisions that the orchestrator had been collecting for the owner during the session (the batch itself was written by the AI).
- **Result obtained:**
  - The orchestrator recommended and took, as recorded in the session log: ADR-0001 to 0005 accepted; the Hexa Fit and Hexa Lines rows (R5 and R6) and the libraries row (F5) of `docs/DESIGN_DECISIONS.md` moved from Proposed to Decided; the choice of storage through two hops (interfaces in layer 3, plugins in layer 4) kept, with the professor's opinion still open; the decisions that the app has no auth or cache decorator and has its own tests, and that "reset progress" clears only the device, kept as they were; no shared key between the app and the API; a date after which the first release goes out offline if no API address exists.
  - In the PR, the change is one documentation commit: the status lines of the five ADRs and of the rows S1, F2, F4, F5, R5 and R6 of `docs/DESIGN_DECISIONS.md` (6 files, 11 lines changed). It changes no code and no wording of any decision.
  - The ADRs went back to Proposed in the same PR. The team had already rejected the same change on 28 November, because it had not reviewed them, and the AI did not check that before accepting them again. Asked whether the whole team had read them, the owner answered no. R5, R6 and F5 stay Decided.
  - What it does not close: the professor's view on the two-hop storage is still an open question.
- **Modifications made by the team:** TODO(team): did you read ADR-0001 to 0005 and the rows R5, R6 and F5 yourselves, do you accept them, and what would you change or reject?
- **Lessons learned / limitations found:** TODO(team): what did you learn about who may accept an architecture decision (the owner delegated it to the AI; the team must still be able to defend it), or what did the AI decide that you would not have?
- **Related commits / PR:** [#40](https://github.com/hexablock-grupo2/hexablock-app/pull/40): `docs(adr): accept ADR-0001 to 0005 and settle R5, R6 and F5`, then `docs(adr): set ADR-0001 to 0005 back to proposed`.

### 2026-12-10 — Composition root: wiring the real app, its real-wiring tests and fixes found for the phone (client)

- **Task / problem:** Connect every finished piece (the four variants, the use cases with their aspects, the storage, the sound, the accounts and the leaderboard, the platform drivers and the screens) into one app that can be played, by hand and without a dependency-injection package, with one registration line per game. Also fix what would have gone wrong on a real Android phone, and test the wiring by running the real app and replacing only the plugins and the network.
- **Tool and model:** Claude Code. Orchestrator: Claude Opus 5.5 (`claude-opus-5-5`). Developer sub-agent: Claude Opus 5.5, effort high. Quality-control sub-agent: Claude Sonnet 5.5 (`claude-sonnet-5-5`), effort high.
- **Prompt (literal or faithful paraphrase):**
  - Owner, literal: "keep going and keep the progress page updated" and "The app will run on a android phone". Requirements recorded in the session log as relayed by another session, not as messages of this session: sound has to work in every variant; a Hexa Fit piece turns in both directions.
  - AI-written brief (the orchestrator's instruction to the developer sub-agent, paraphrased from the session log, not the owner's prompt): build the composition root on top of the layer 3 code of the previous waves, the platform drivers and the screens; wire the sound lifecycle observer; set the handler for uncaught errors; start the web music only after the first tap; log an invalid API address; scope the progress and both syncs by account, so that two accounts on one phone never mix; create one leaderboard sync shared by Home and Result; keep the generic code free of any game name.
- **Result obtained:**
  - `lib/main.dart` starts `AppLauncher`, which builds one `AppComposition`. `lib/frameworks/di/` has one file per concern: `variants.dart` (the list of games, one line per game), `variant_wiring.dart` (turns any variant module into a playable game; Abstract Factory), `app_storage.dart`, `server_gateways.dart` (the API, or an offline server when there is no address), `app_audio.dart` (two `PluginSoundPlayer` objects, music at a lower volume, the saved mutes, the lifecycle observer), `app_use_cases.dart` (the use cases that belong to no game, wrapped by the aspects), `app_screens.dart`, `app_drivers.dart`, `app_launcher.dart` (loading, an error screen with retry, an orderly close) and `uncaught_errors.dart` (logs the type and the place of an error nobody caught, never its message).
  - Decisions in the design, to defend: the sound listener wraps the session repository, so it hears new and restored games in the same way and each game brings its own sound table; recording a result and both syncs run through `PerOwnerCommand`, so nothing of one account goes to another, with one leaderboard sync for the whole app (two would send the same result twice); logging in, syncing and reading a leaderboard are retried once and registering and moves are not, because repeating them is not safe; with no `API_BASE_URL` there are no account or leaderboard buttons, and an invalid address is logged and also means offline; in a browser the music waits for the first tap.
  - A new game is its own files plus one line in `variants.dart`, its title and hint in both ARB files (two lines in `keyed_texts.dart`), its asset folder in `pubspec.yaml` if it has levels, and its sound files if they are new. A test fails when the title or the hint is missing. `packages/hexa_adapters/README.md` lists these steps.
  - Fixed for the phone: the audio plugin asked for a frame, and for the position, on every frame while a player played, and the music never ends, so the app drew without rest (the music player no longer has that updater; nothing reads the position and looping does not depend on it); the plugin copied the sounds to a new folder at every start (now always the same folder); Android 15 draws the app under the system buttons, which covered the end of the settings, leaderboard and login screens; a white flash at start (the window now has the dark colour of the app); the result screen waited for the server before offering the next level, more than 20 seconds when there was no answer. The placeholder home screen was removed.
  - Real-wiring tests, in `test/frameworks/di/` with the helpers in `test/support/`: they run the real app and replace only the plugins and the network. For each of the four games a move plays its effect, a muted game plays none, the game is the same after opening the app again and it still sounds afterwards; unmuting the effects; the music after hiding the app; no new frames while only the music plays; a finished Hexa Fit level plays its sound and unlocks the next; the best score of Hexa Lines, Hexa Merge and a Hexa Sort level survives opening the app again; the language changes at once, and a reset progress comes back only when the account syncs, as the screen says; with a fake server, login, sync, leaderboard, levels of the server and two accounts; no address, a wrong address, no connection, a server that never answers and a storage that fails at the start.
  - Wiring checked by mutation: the log records that 15 of 15 deliberate wiring mistakes were caught by the tests (430 app tests at that point).
  - Audit (independent read-only quality-control sub-agent): no blocker and 2 majors. One was that the reset is undone by the next sync (documented behaviour: the API has no delete, and the settings screen says so); the other was that the claim "one registration line per game" needed the real list of what a new game needs, now written in the README and in a test. Fixes were sent back to the author.
  - Final figures, run by an agent on the head of the PR: 587 app tests and 889 `hexa_adapters` tests pass; format and analysis clean; the web build passes. CI was green (8 of 8 checks) at 22:25 UTC, waiting for a teammate's approval.
  - Known limits, written in the PR: nothing has run on a real phone, and the debug APK of this PR would be the first with the sound and storage plugins; the release APK removes unused code and needs its own try; there is no log out (the orchestrator, i.e. the AI, decided to add it right after this PR so as not to delay the first APK); the app icon is still the Flutter logo; turning a piece, undo and redo make no sound; the best score is saved but no screen shows it; pressing Back at the exact moment a login answers can close the home screen; the reset of the progress clears this device only; every APK built by CI has a different debug signature, so a newer one does not install over an older one.
- **Modifications made by the team:** TODO(team): which files of `lib/frameworks/di/` did you read, can you explain the wiring of one game from the registration line to the screen, and what did you change or reject?
- **Lessons learned / limitations found:** TODO(team): what did you learn from tests that run the real app with fake plugins, and from bugs that only a real phone shows (frames, backups, the Android bar), or what did the AI get wrong or leave out?
- **Related commits / PR:** [#40](https://github.com/hexablock-grupo2/hexablock-app/pull/40) (subjects only, because a rebase merge changes the hashes):
  - `feat(ui): connect the screens, games, storage and server into a playable app`
  - `test(ui): play the real app with fake plugins and a fake server`
  - `fix(ui): keep buttons clear of the android bar and open without a white flash`
  - `perf(audio): stop drawing a frame all the time while the music plays`
  - `refactor(ui): remove the placeholder home screen`
  - `fix(leaderboard): offer the next level without waiting for the server`
  - `refactor(ui): load the settings once and name the rule that opens levels`
  - `test(ui): play more of the real app in the tests`
  - `docs(readme): list everything that a new game needs`

## 3. Critical evaluation

> Fill in near the end of the project.

- **Approximate percentage of code with AI assistance:** TODO
- **Cases where AI was wrong or suboptimal, and how we detected and fixed them:** TODO
- **Team reflection on the impact on productivity and quality:** TODO
