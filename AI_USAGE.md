# AI Usage

> Required by section 7.2 of the project statement. Every significant use of AI must be logged here.
> The team is responsible for all delivered code and must be able to explain any part of it.
>
> **Scope of the task log.** Following the course professor's guidance, this log covers AI use on what the course evaluates: game and API logic, architecture, generics, patterns, project structure and tests. Queries and tooling setup (GitHub settings, CI housekeeping, repository configuration) also used AI but are not logged task by task.

## 1. Tools used

| Tool | Model / version | Role in our workflow | Used by |
| --- | --- | --- | --- |
| Claude (claude.ai Project chat) | TODO | Architecture tutoring, design review, step-by-step guides | TODO |
| Claude Code (Code tab, Claude Desktop) | Claude Opus 5.5 (`claude-opus-5-5`) | Implementation assistance inside the repo, reviews, repository setup | TODO |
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

## 3. Critical evaluation

> Fill in near the end of the project.

- **Approximate percentage of code with AI assistance:** TODO
- **Cases where AI was wrong or suboptimal, and how we detected and fixed them:** TODO
- **Team reflection on the impact on productivity and quality:** TODO
