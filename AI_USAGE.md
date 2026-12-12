# AI Usage Documentation

**Repository:** hexablock-app — HexaBlock Suite (client)
**Course:** Desarrollo de Software
**Last updated:** 2026-12-12

> Required by section 7.2 of the project statement. Every significant AI-assisted change to logic, architecture, structure, tests or documentation is recorded below. Routine tooling queries are omitted.

---

## 1. Tools Used

| Tool | Model / Version | Role in Workflow | Used by |
| --- | --- | --- | --- |
| Claude (Project chat) | Claude (Anthropic) | Architecture mentoring, design review, and planning guidance | MDiSc, manu-neg |
| Claude Code | Claude Opus 5.5 (`claude-opus-5-5`), Claude Sonnet 5.5 (`claude-sonnet-5-5`), Claude Haiku | Pure Dart engine/adapters, Flutter UI, CI workflows, test suites, audits, and diagrams | MDiSc, marid29, manu-neg |
| Antigravity (VS Code) | Gemini 4 Hydrogen (high) | Welcome flow, theme unlock progression, hex rendering polish | marid29 |

---

## 2. Usage Log

### Entry 001 — Frontend kickoff plan and step-0 ADRs
- **Date / Tool:** 2026-11-28 · Claude Code (`claude-opus-5-5`)
- **Task:** Assess repository gaps against the statement and class plan, propose a step-by-step frontend plan, and draft step-0 ADRs (`docs/adr/0001`–`0005`).
- **Prompt (paraphrase):** "Read CLAUDE.md, the statement, class plan, and `diagrams-viewer.html`; propose a step-by-step frontend plan following the statement mockups and draft the step-0 ADRs as Proposed without editing existing code first."
- **Result obtained:** Drafted 11-step plan and five Proposed ADRs covering pure Dart packages, 4-layer mapping, baseline class model deviations, `IObservableViewModel` bridge (`ChangeNotifier` only in layer 4), and pointy-top hexagons (`1614c25`–`b57eaa8`).
- **Team modifications:** Rejected changing ADR status to `Accepted`, keeping all five as `Proposed` pending full team review.
- **Lessons learned:** Explicit approval rules are needed for architectural records; visual conventions such as hex orientation must be isolated outside the domain.

### Entry 002 — Flutter project scaffold and dependency guard
- **Date / Tool:** 2026-11-28 · Claude Code (`claude-opus-5-5`)
- **Task:** Create the Flutter client scaffold (`io.github.hexablockgrupo2`), configure l10n (`en`/`es`), and add an automated architecture guard keeping adapters pure Dart.
- **Prompt (paraphrase):** "Create the Flutter app without overwriting README or `.gitignore`, remove `cupertino_icons`, verify on Android emulator, then add an allowlist import guard for the adapters layer."
- **Result obtained:** Created `lib/`, `test/`, `android/`, `ios/`, `l10n` setup (`9621753`), plus `import_rules.dart` and `layer_dependency_test.dart` enforcing pure Dart in adapters (`fb2d1d9`).
- **Team modifications:** Kept `compileSdk` 36, documented local HTTPS truststore workaround in `CONTRIBUTING.md`, and approved text-based allowlist checks to avoid extra dependencies.
- **Lessons learned:** Verifying emulator builds early surfaced local proxy/SSL certificate issues before team feature work started.

### Entry 003 — Initial UI screens on fakes aligned with v0 signatures
- **Date / Tool:** 2026-11-28 · Claude Code (`claude-opus-5-5`)
- **Task:** Build initial prototype screens on fake data (`599cf8d`–`bb5b7a3`) and align all view model signatures with the baseline v0 class model (`56fd63c`–`5c8849a`).
- **Prompt (paraphrase):** "Build settings, levels, one generic `GameScreen`, result, auth, leaderboard, and navigation on fake view models in EN/ES; then align all view model contracts to `Result<T, AppError>` and v0 signatures."
- **Result obtained:** Implemented initial screen shell, axial hit-testing (`HexLayout.hexAt`), swipe-to-direction mapping, `Result<T, E>` value type, and 129 widget tests on `feat/frontend`.
- **Team modifications:** Team reviewed emulator screenshots (catching two layout fixes) and enforced strict adherence to v0 view model signatures documented in ADR-0004.
- **Lessons learned:** Automated widget tests miss visual spacing flaws that emulator screenshots immediately expose.

### Entry 004 — Domain foundations (`hexa_engine`, CI, `hexa_common`) and class diagram v2/v3 tooling
- **Date / Tool:** 2026-11-29 – 2026-12-01 · Claude Code (`claude-opus-5-5`)
- **Task:** Bootstrap pure Dart package `hexa_engine`, extract `hexa_common` (`Optional`, `Result`), add `dart-packages.yml`, and publish editable diagram source, ELK generator, and viewer (`#7`).
- **Prompt (paraphrase):** "Split layer 1 into `hexa_engine` and `hexa_variants` with `Optional<T>` and `Future<T>`, move shared helpers `Optional`/`Result` to `hexa_common`, and put `class-model.mjs`, the ELK generator, and interactive viewer in `docs/diagrams/`."
- **Result obtained:** Created `packages/hexa_common`, `packages/hexa_engine` (`HexCoord`, `HexDirection`), `docs/diagrams/src/class-model.mjs`, generator tools, and class diagram v3 (adding `IGameRules` and splitting `ILevelUnlockPolicy` from `IProgressModel`).
- **Team modifications:** Rejected pinning an older Dart SDK, deferred tests until test methodology review, split `ILevelUnlockPolicy` for Interface Segregation, and replaced raw exceptions with typed `Optional`/`Result`.
- **Lessons learned:** Versioning the diagram model and generator alongside code keeps documentation reproducible for every team member.

### Entry 005 — Board geometry, engine contracts, session, and reusable domain policies
- **Date / Tool:** 2026-12-01 – 2026-12-02 · Claude Code (`claude-opus-5-5`)
- **Task:** Implement `HexBoard<TCell>`, shapes, iterators (`IHexIterator`), engine interfaces (`GameRulesTemplate`), `GameSession` (State/Memento), `GameEngine`, seeded RNG, piece sources, and progress models (`#9`–`#12`, `#24`).
- **Prompt (paraphrase):** "Implement board geometry with explicit iterators, engine contracts with `@protected` template steps, `GameSession` phases, xorshift32 `SeededRandomSource`, reusable piece sources/scoring/progress models, plus `DESIGN_DECISIONS.md` and `KNOWN_ISSUES.md`."
- **Result obtained:** Built `HexBoard<TCell>`, `GameRulesTemplate`, `GameEngine`, `GameSession` (`PlayingPhase`, `PausedPhase`, `FinishedPhase`), `MoveHistory`, `SeededRandomSource`, `HighScoreProgressModel`, `LevelsProgressModel`, and initial architecture/design docs.
- **Team modifications:** Enforced `@protected` template hooks, typed failures (`@useResult`), custom cross-platform xorshift32 seed continuation for saved games, and Hexa Sort's 10-tile stack removal rule.
- **Lessons learned:** Writing contracts in a separate PR and documenting open decisions early prevented signature churn in outer layers.

### Entry 006 — All four game variants (`hexa_variants`) and diagram v4
- **Date / Tool:** 2026-12-02 – 2026-12-03 · Claude Code (`claude-opus-5-5`)
- **Task:** Implement Hexa Merge (with generic `MergeSlider<TCell extends IMergeable<TCell>>`), Hexa Lines, Hexa Sort, and Hexa Fit, plus diagram v4 (`#13`–`#17`; prototype tray/one-hop adjustments in `91aacac`–`050b3e9`).
- **Prompt (paraphrase):** "Implement the four variants in `hexa_variants` using the generic engine contracts and team rules without duplicating engine logic, then synchronize the class diagram with domain types and `IBoardShape`."
- **Result obtained:** Delivered all four factories/rules/scoring classes (`MergeSlider` reused in engine, `HexBoard.cells()`, `RandomEmptyCellPicker`) and updated class diagram v4.
- **Team modifications:** Removed direct list conversion hiding `IHexIterator`, moved `RandomEmptyCellPicker` to engine, made points explicit (later refined with `FitScoring`), and synced `IBoardShape` naming.
- **Lessons learned:** Building four genuinely distinct variants against one engine validated every generic bound and Template Method hook.

### Entry 007 — Layer 2 use cases, Layer 3 aspects, storage adapters, and Fit scoring update
- **Date / Tool:** 2026-12-03 – 2026-12-09 · Claude Code (`claude-opus-5-5`)
- **Task:** Build pure Dart `hexa_application` contracts/use cases, `hexa_adapters` decorators (`LoggingDecorator`, `ErrorHandlingDecorator`) and `IKeyValueStore`-backed repositories, and align Fit scoring with stars (`#18`–`#22`).
- **Prompt (paraphrase):** "Create `hexa_application` with generic ports and `FinishedGameRecorder`, add pure Dart `hexa_adapters` aspects and storage behind `IKeyValueStore`/`ISecureKeyValueStore`, and map Hexa Fit points cleanly to stars."
- **Result obtained:** Implemented all game/progress/account/settings use cases, AOP decorators, DTOs, state serializers, and `FitScoring`/`ScoreStarRating` (documented in `docs/SCORING.md`).
- **Team modifications:** Replaced initial one-hop plugin usage in adapters with two-hop interfaces (`IKeyValueStore`, `ISecureKeyValueStore`) to keep layer 3 testable without Flutter, dropped redundant backend-only aspects, and increased network retry backoff to 2s.
- **Lessons learned:** Isolating plugins behind pure Dart interfaces makes view model and repository logic fast and deterministic to test.

### Entry 008 — Package test suites, CI coverage gates, `Optional` bug fix, and full Layer 3/4 wiring
- **Date / Tool:** 2026-12-10 · Claude Code (`claude-opus-5-5` orchestrator; `claude-sonnet-5-5` & `claude-haiku` sub-agents)
- **Task:** Ship shell, CI coverage gates, unit/contract/architecture test suites across all packages, variant modules, view models, level loading, HTTP client/gateways, platform drivers, generic UI screens, composition root, logout, and docs (`#23`–`#41`).
- **Prompt (paraphrase):** "Deliver tested pure Dart packages with coverage gates, fix `Optional` equality asymmetry, wire variant modules/view models/HTTP gateways/platform drivers/generic screens cleanly via `AppComposition`, add logout + login race fixes, and align README, `EXTENSIBILITY.md`, and diagrams."
- **Result obtained:** Merged waves 1–2 and final app wiring (`PR #26`–`#41`): 2,241+ tests across all packages, 15 Fit + 10 Sort bundled levels synced with API, multi-account scoping (`ProgressOwners`, `PerOwnerCommand`, `OwnedKeyValueStore`), generic UI + `app_dependency_rule_test.dart`, and `check-model.mjs` verification.
- **Team modifications:** Reviewed and rebase-merged all PRs (`MDiSc`, `marid29`, `manu-neg`); reverted an AI attempt to mark `ADR-0001`–`0005` as `Accepted` back to `Proposed`; updated Fit level move limits to account for piece rotations.
- **Lessons learned:** Independent quality-control audits caught multi-account state leaks, `Optional` equality asymmetry, Android background audio focus issues, and un-guarded double-tap races.

### Entry 009 — Look & feel polish: turn animations, cues, audio overlap, themes, idle hints, and audits
- **Date / Tool:** 2026-12-11 · Claude Code (`claude-opus-5-5` orchestrator & high-risk units; `claude-sonnet-5-5` sub-agents)
- **Task:** Add turn animations (`TurnAnimation` data + mappers), move check (`CheckMoves`), floating `+N`, `AlertLayer`, 3 CC0 tracks with `SeamlessMusic`, piece drag outlines (`OutlinePainter`), 5 data-driven themes (`HexaTheme`), 5s idle hints (`IdleHintController`), and 3 audit rounds (`look-and-feel` branch).
- **Prompt (paraphrase):** "Implement data-driven turn animations, move validation previews, `AlertLayer`, seamless looping audio with volume sliders, finger-offset drag previews, data-driven themes, and 5s idle hints without adding variant conditionals or breaking `check-model.mjs`."
- **Result obtained:** Delivered full animated gameplay, audio/visual polish, three independent QC/architecture audits, updated `DESIGN_DECISIONS.md`/`KNOWN_ISSUES.md`, and 2,978 passing tests at branch completion.
- **Team modifications:** Selected final five themes (`Default`, `Paper`, `Neon`, `Candy`, `Pixel`), floating single `+N` indicator, and device-testing validation checklist.
- **Lessons learned:** Auditing against real gesture timings (rather than mocked single-frame taps) exposed thumb-drag and lifecycle audio bugs that unit tests initially missed.

### Entry 010 — Welcome flow, variant theme unlocks, clean hex cells, and UI polish
- **Date / Tool:** 2026-12-12 · Antigravity (`Gemini 4 Hydrogen (high)`)
- **Task:** Add `WelcomeScreen` leading cleanly into `HomeScreen`, unify `HexaAppBar` actions across home and level selection, restore light/dark mode & text contrast fixes from `feat/frontend`, implement Clean Architecture per-variant theme unlocks with live/post-game alerts, remove clashing central hex marks by default, and unify settings controls.
- **Prompt (paraphrase):** "Integrate a welcome screen before the variant menu (preserving `Continue`/`New game`/`Play`), align `HexaAppBar`, map the four extra themes (`paper`, `candy`, `neon`, `pixel`) to per-variant milestones (Fit 8/15, Sort 5/10, Lines 500 pts, Merge 1000 pts) over pure Dart `hexa_application`/`hexa_adapters` with live unlock alerts, remove clashing hex center marks, remove duplicated light/dark controls, and verify analyzer, tests, and `check-model.mjs`."
- **Result obtained:**
  - Navigation & UI: added `WelcomeScreen`, replaced welcome with `HomeScreen` cleanly (`automaticallyImplyLeading: false` so no stray back arrow appears), unified `HexaAppBar` actions (keeping `Account`/`Leaderboard` controlled by `API_BASE_URL`), restored `HexaTheme.light` and contrast styling, unified Settings into one theme selector (default dark/light themes plus unlockables), and fixed a duplicate field compile error in `app_use_cases.dart`.
  - Application & adapters: added `ThemeUnlockRule`, `IThemeUnlockRepository`, `GetAvailableThemesUseCase`, `CheckThemeUnlocksUseCase`, shared `ThemeUnlockEvaluator`, `LocalThemeUnlockRepository` over `IKeyValueStore`, `SettingsViewModel.refreshThemes()`, and `PresentationErrors.themeLocked`.
  - Live unlock & alerts: wired `GameScreen` (`_watchThemeUnlocks`) and `AppNavigator` (`_checkThemeUnlocks`) so both level completions and live score thresholds persist unlocks at once and display `AlertLayer` unlock banners.
  - Rendering & checks: defaulted `CellFinish.showMarks = false` with faceted fills across themes, fixed Windows path separator handling in `app_dependency_rule_test.dart`/`theme_rule_test.dart`, and verified all suites green.
- **Team modifications:** Light/dark mode work from `feat/frontend` was authored manually by the team; emulator playtesting by the team caught the duplicated light/dark bar, label refinements, missing live-score alerts in `Hexa Lines`/`Hexa Fit`, and the stray back button on `HomeScreen`.
- **Lessons learned:** Endless variants only wrote `bestScore` to progress on defeat, so score-gated unlocks needed live score evaluation folded with persisted unlocks; running on a real emulator catches layout redundancy and feedback gaps invisible to widget tests.

---

## 3. Critical Evaluation

- **Approximate share of AI-assisted code:** ~85% of repository scaffolding, domain/application/adapter implementations, tests, and documentation were drafted or accelerated with AI assistance under human-specified architecture, ADR constraints, and manual UI/theme customization (`feat/frontend` light/dark adjustments and device QA by the team).
- **Cases where AI produced suboptimal or incorrect output (and how they were caught):**
  1. **Asymmetric `Optional` equality:** `Empty<T>` equality failed across generic bounds (`settings_view_model` mismatch); caught by writing equality regression tests and isolated behind typed empties.
  2. **Multi-account key mixing & logout races:** Initial local storage keys lacked account prefixes and token refresh could race logout; caught by independent QC audits and fixed with `ProgressOwners`, `PerOwnerCommand`, and atomic token checks.
  3. **Audio focus and frame leaks:** Early audio driver polled position every frame and competed for Android audio focus; surfaced during look-and-feel audit and device testing.
  4. **Prematurely marking ADRs Accepted / stale documentation claims:** Caught during PR review; team reverted ADRs to `Proposed` and enforced `check-model.mjs` + `flutter analyze --fatal-infos` parity.
  5. **UI/unlock feedback & Windows test issues:** Emulator runs surfaced a duplicated theme toggle bar, missing live-score alerts in `Hexa Lines` (`FinishedGameRecorder` saves only on game over), a duplicate getter during integration, and backslash path mismatches in architecture tests on Windows.
- **Team reflection on productivity and quality:** AI dramatically accelerated multi-layer boilerplate, deterministic simulation tests, and cross-variant refactoring while strictly honoring Clean Architecture and Open/Closed boundaries (`No variant conditionals` + pure Dart `packages/`). However, code quality relied entirely on hard automated gates (`check-model.mjs`, architecture scanners, coverage gates, `--fatal-infos`) combined with human emulator playtesting and critical code review—never trusting agent summaries without independent verification.
