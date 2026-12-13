# AI Usage Documentation

**Repository:** hexablock-app — HexaBlock Suite (client)
**Course:** Desarrollo de Software
**Last updated:** 2026-12-13

> Required by section 7.2 of the project statement. Every significant AI-assisted change to logic, architecture, structure, tests or documentation is recorded below. Routine tooling queries are omitted.

---

## 1. Tools Used

| Tool | Model / Version | Role in Workflow | Used by |
| --- | --- | --- | --- |
| Claude (Project chat) | Claude (Anthropic) | Architecture mentoring, design review, and planning guidance | MDiSc, manu-neg |
| Claude Code | Claude Opus 5.5 (`claude-opus-5-5`), Claude Sonnet 5.5 (`claude-sonnet-5-5`), Claude Haiku | Pure Dart engine/adapters, Flutter UI, CI workflows, test suites, audits, and diagrams | MDiSc, marid29, manu-neg |
| Antigravity (VS Code) | Gemini 4 Hydrogen (high) | Welcome flow, theme unlock progression, hex rendering polish, Vercel deployment, interactive class diagram, and final documentation | MDiSc, marid29 |

---

## 2. Usage Log by Team Member

Entries are grouped by the team member who directed the AI session and owned the resulting commits/PRs, in chronological order within each section.

| Team member | Areas covered | Section |
| --- | --- | --- |
| **MDiSc** | Architecture & class diagram design reviews, shared kernel (`hexa_common`), generic engine (`hexa_engine`), 4 game variants (`hexa_variants`), Layer 2 use cases (`hexa_application`), Layer 3 AOP & storage, Vercel web deployment, Welcome/unlock polish, interactive core class diagram & final docs | [MDiSc](#mdisc) |
| **marid29** | Initial Flutter frontend kickoff, ADRs 0001–0005, Layer 3 dependency guard & screens (`feat/frontend`), Welcome flow, Light/Dark mode, milestone theme unlocks & faceted hex rendering | [marid29](#marid29) |
| **manu-neg** | Orchestrated Flutter app shell & CI coverage gates, frozen Layer 3 contracts, audio/levels/HTTP/logout, full package & real-wiring test suites, and Look & Feel (turn animations, hints, music, themes & audits) | [manu-neg](#manu-neg) |

---

### MDiSc

#### Entry 000a — Client class diagram: design review round 6 (corrections C16–C22)

- **Date:** 2026-11-25
- **Task / problem:** Resolve the open corrections of the client class diagram v1 (pause handled with the State pattern, screens and the ViewModel contract, saving and continuing a game, Template Method on the turn) and the questions they raised (class naming, what use cases return).
- **Tool and model:** Claude Code (Code tab, Claude Desktop), Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** Seven iterative Spanish review prompts covering State for pause and finished phases, DTO-in/`Promise<Result>`-out ViewModel contracts, CQS separation (`GetActiveGameUseCase`), continue-game session persistence, renaming the turn abstract class to `GameRulesTemplate` without the `I` prefix, descriptive naming across the diagram, and trade-offs for use-case return types.
- **Result obtained:** Decisions recorded in the corrections log: State with a single `FinishedPhase` keeping `GameOutcome`, played time computed by phases, `IClock` kept in application layer with time passed as data to domain, ViewModels taking DTOs and returning `Result`, separate `GetActiveGameUseCase` query, per-variant state serializer, `GameRulesTemplate`, nine descriptive renames, and the rule that use cases never return entities/aggregates.
- **Modifications made by the team:** Questioned separate victory/defeat states and objected to infrastructure-to-domain dependency (moving `IClock` back to Layer 2); proposed the DTO-in/`Result`-out ViewModel contract and pause-menu screen; chose "continue game"; required dropping the `I` prefix on `GameRulesTemplate`, kept `GameOutcome`, chose `PlayableVariant`, and flagged `@nonVirtual` as an implementation detail out of place in a class diagram.
- **Lessons learned / limitations found:** Pushing back on AI suggestions before accepting changes caught unnecessary complexity (extra states) and language-specific implementation noise (`@nonVirtual`) early at the design stage.
- **Related commits / PR:** Architectural design baseline archived in `_context/design-drafts/` and published in [#7](https://github.com/hexablock-grupo2/hexablock-app/pull/7).

#### Entry 000b — Client class diagram v2: applying corrections and simplifying

- **Date:** 2026-11-26
- **Task / problem:** Apply accepted corrections to the editable diagram model, regenerate the diagram, and prune redundant classes and DTOs across application and adapter layers.
- **Tool and model:** Claude Code (Code tab, Claude Desktop), Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** Asked to apply the accepted corrections and then audit every layer for classes that could be simplified or reused (challenging redundant view DTOs, animations in the diagram, and whether State phases duplicated existing logic).
- **Result obtained:** Model v2 with regenerated SVG and viewer; six reductions (C23): removed animations from the class diagram, reused `AppError` instead of an extra error DTO, collapsed three leaderboard classes into one, dropped `AuthTokensDto`, reused `LevelSlot`, and merged pause/resume into `SetPausedUseCase` (212 → 205 classes).
- **Modifications made by the team:** Initiated the simplification pass that exposed three redundant DTOs previously proposed by the AI, removed low-level animation noise from the diagram, and challenged State phases before approving them.
- **Lessons learned / limitations found:** Visualizing the full model exposed duplicate DTOs that looked reasonable in isolated text proposals; establishing the rule "create a DTO only when converting data" kept the architecture lean.
- **Related commits / PR:** Published in [#7](https://github.com/hexablock-grupo2/hexablock-app/pull/7).

#### Entry 000c — Design pattern audit of the class diagram (review pass 2)

- **Date:** 2026-11-26
- **Task / problem:** Audit where design patterns were missing, unrepresented, or misapplied across the class diagram and build a justification catalog.
- **Tool and model:** Claude Code (Code tab, Claude Desktop), Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** Redirected the review from role-mapping explanations to a gap audit; questioned why Hexa Fit differed from other variants, why Prototype was claimed, why Memento beat Command for undo, why `HexBoard` depended on concrete iterators instead of an interface, and requested an explicit `IHexIterator<T>` plus a pattern summary table.
- **Result obtained:** Corrections C24–C29: aligned Hexa Fit rules with `IPieceSource` via `FitPiece`, removed redundant `ScoreChanged` event, made sound mapping data-driven by event name, dropped the false Prototype claim, added explicit `IHexIterator<T>` with board-created traversals, and produced the pattern catalog.
- **Modifications made by the team:** Redirected the AI from a quiz format to an audit, insisted on explicit framework-independent `IHexIterator<T>`, caught concrete-iterator coupling on `HexBoard`, and removed Prototype where it was not genuinely used.
- **Lessons learned / limitations found:** Auditing against the actual diagram caught false pattern claims (Prototype) and hidden coupling (`HexBoard` to concrete iterators) that earlier text reviews missed.
- **Related commits / PR:** Published in [#7](https://github.com/hexablock-grupo2/hexablock-app/pull/7).

#### Entry 006 — Domain layer foundations: `hexa_engine` package, CI and core value types (client)

- **Date:** 2026-11-29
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
- **Lessons learned / limitations found:** Enforcing Clean Architecture via separate pure Dart packages (`pubspec.yaml`) turns architectural rules into compile-time checks instead of relying on code review. Catching the AI's pinned older Dart SDK early avoided toolchain drift across the team.
- **Related commits / PR:** [#7](https://github.com/hexablock-grupo2/hexablock-app/pull/7)

#### Entry 007 — Client class diagram v2 published in `docs/diagrams` (client)

- **Date:** 2026-11-29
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
- **Lessons learned / limitations found:** Iterating over an editable diagram model before writing engine code surfaced design mismatches early, though the full 209-class dump grew too large to read at a glance and later had to be distilled to a focused core view.
- **Related commits / PR:** [#7](https://github.com/hexablock-grupo2/hexablock-app/pull/7)

#### Entry 008 — Class diagram source, generator and viewer in the repository; class diagram v3 (client)

- **Date:** 2026-12-01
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
- **Lessons learned / limitations found:** Peer review caught a subtle ISP violation (`HighScoreProgressModel` carrying level-unlocking logic) and showed why keeping the diagram's source and generator inside the repository is essential for maintainability.
- **Related commits / PR:** [#7](https://github.com/hexablock-grupo2/hexablock-app/pull/7)

#### Entry 009 — `hexa_common`: a package for the helpers every layer uses (client)

- **Date:** 2026-12-01
- **Task / problem:** `Optional` and `Result` lived in the domain package, `hexa_engine`, but they are not game concepts and every layer needs them. The Flutter app had to import the domain only to use them, and it had already written its own copy of `Result`.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "I am thinking of moving the generic helpers that many parts of the code use, such as `Optional` and `Result`, out of the domain into their own package, so it is clear that they are tools to meet the project's rules and not business concepts. Is this a sound way to solve the problem, what are its costs, and what should and should not go there?" Follow-up: "Yes, do it in the engine foundations pull request."
- **Result obtained:**
  - Analysis: only language-level helpers go in the new package. The engine's own generics (`HexBoard<TCell>`, `IGameRules`…) are game concepts and stay in the domain, and `AppError` stays in layer 2. A package with no dependencies that every layer uses works like the standard library, so it does not break the dependency rule.
  - `packages/hexa_common`: a pure Dart package with no dependencies, holding `Optional` and `Result` (moved from `hexa_engine` with their history), plus a README with the rule for what may go in it.
  - `hexa_engine` no longer exports the two types. Class diagram: `Optional` and `Result` move from layer 1 to a new bottom band, "Common helpers · used by every layer".
- **Modifications made by the team:** The idea of a separate package came from the team; Claude assessed it, proposed the name and limited its contents to helpers with no game concepts.
- **Lessons learned / limitations found:** Isolating language-level helpers (`Optional`, `Result`) in a zero-dependency shared kernel (`hexa_common`) prevented outer layers from importing the domain purely for utility types and eliminated duplicated `Result` definitions.
- **Related commits / PR:** [#7](https://github.com/hexablock-grupo2/hexablock-app/pull/7)

#### Entry 010 — Generic board, shapes, pieces and board traversals (client)

- **Date:** 2026-12-01
- **Task / problem:** Continue the domain layer with the single generic board that the four variants share, following the "board geometry and traversals" group of class diagram v3.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Continue the domain layer with the board, on top of the engine foundations branch. Implement the board geometry group of class diagram v3 with its signatures: the three axes, the board shape interface with the hexagon and figure shapes, lines, pieces, and `HexBoard<TCell>` with `cellAt` returning `Optional`. Make the Iterator pattern explicit: `IHexIterator` with axis-line, neighbour and ring traversals created by the board, so whoever walks the board only knows the interface. Keep the package pure Dart and leave tests out of this pull request."
- **Result obtained:**
  - `HexAxis`, `BoardShape` with `HexagonShape` and `FigureShape`, `HexLine` and `Piece` (rotation and placement), in `lib/src/geometry/`.
  - `HexBoard<TCell extends Object>`, which is immutable (`put` and `clear` return a new board) and takes `Optional` from `hexa_common` (the engine's only dependency), and the explicit Iterator: `IHexIterator<T>` with `AxisLineIterator`, `NeighborIterator` and `RingIterator`, in `lib/src/board/`. The concrete iterators are not exported.
  - The package README documents the new bounded generic and why the iterators stay private.
  - Format and analysis clean. The behaviour was checked with tests kept outside the repository, because the team decided to focus tests on the backend.
- **Modifications made by the team:** After review, the team decided that failures belong in the type: an iterator's `next()` answers an `Optional`, empty after the last element, instead of throwing. Concrete iterators were kept package-private so callers depend only on `IHexIterator<T>`.
- **Lessons learned / limitations found:** Making `HexBoard<TCell>` immutable and exposing traversals through `IHexIterator<T>` eliminated shared-state mutation bugs and let all four variants reuse the exact same board geometry.
- **Related commits / PR:** [#9](https://github.com/hexablock-grupo2/hexablock-app/pull/9)

#### Entry 011 — Engine contracts: interfaces, the turn template and their value types (client)

- **Date:** 2026-12-01
- **Task / problem:** Before writing the engine's concrete classes, put all of its contracts in code, so the team can check the skeleton of the domain against the class diagram while it is still cheap to change.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Next pull request: only the engine's interfaces and abstract classes from class diagram v3, plus the small types their signatures need, with no implementations of the engine, the session or the variants. Follow the diagram's signatures, group the files like the diagram's groups, and explain each one so I can review the design before approving."
- **Result obtained:**
  - 15 interfaces: `IGameRules`, `IGameState`, `IScoringPolicy`, `IStarRating`, `IPieceSource`, `IMergeable`, `IUndoable`, `IRedoable`, `ITimed`, `IRandomSource`, `IRandomSeeded`, `IProgressModel`, `ILevelUnlockPolicy`, `IGameEventListener` and `ISessionPhase`.
  - The abstract class `GameRulesTemplate`, with the fixed turn order (validate → apply → resolve → evaluate) and `resolve` as a hook. The steps are `@protected` (package `meta`, the engine's only new dependency), like the `#` of the class diagram. A probe outside the repository showed the analyzer flags a call from outside the hierarchy, and that an override must repeat `@protected` to stay covered.
  - The value types their signatures need: `Score`, `GameOutcome`, `GameId`, `LevelId`, `LevelProgress`, `PlayerProgress`, `RejectionReason`, `StateChange`, `ResolvedTurn`, `GameEvent` (with the shared events `MoveWasRejected` and `GameOver`), `PlayStats` and `GameResult`.
  - The package README documents the new bounded generics. Format and analysis clean. The template was checked with a fake variant, in tests kept outside the repository.
- **Modifications made by the team:** The team asked for this pull request to contain only interfaces and abstract classes, so the skeleton could be reviewed before the implementations. The AI first left the template's steps public and documented; the team chose `@protected` instead. The AI then proposed exceptions when `undo`, `redo` or a piece source's `next` are called without checking first; the team chose to keep failures in the type (`Result` and `Optional`, marked `@useResult`) and decided that a finished game cannot be paused or resumed.
- **Lessons learned / limitations found:** Reviewing contracts in isolation before writing concrete implementations caught visibility issues (`@protected`) and exception-vs-`Result` inconsistencies while changes were still cheap.
- **Related commits / PR:** [#10](https://github.com/hexablock-grupo2/hexablock-app/pull/10)

#### Entry 012 — Client design decisions and known issues documents (client)

- **Date:** 2026-12-01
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
- **Lessons learned / limitations found:** Centralizing design decisions and known issues in the repository eliminated silent drift across branches and made open trade-offs (such as two-hop storage and game-rule edge cases) visible to the entire team.
- **Related commits / PR:** [#24](https://github.com/hexablock-grupo2/hexablock-app/pull/24), which replaced [#8](https://github.com/hexablock-grupo2/hexablock-app/pull/8)

#### Entry 013 — Generic engine and game session (client)

- **Date:** 2026-12-02
- **Task / problem:** Implement the heart of the single generic engine: the engine that plays one turn of any variant, and the game session that keeps a game over time (pause, time played, undo and redo, result), plus the abstract factory that builds each variant's family. It must follow class diagram v3 and the team's rule that failures a player can cause are part of the type.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Continue the domain layer with the engine and the game session, on top of the engine contracts: `GameEngine`, `GameSession` with its three phases, `MoveHistory` with the undo policy, `GameSnapshot`, `PlayedTurn`, `VariantCapabilities` and the abstract `GameVariantFactory`. Follow the signatures of class diagram v3 and keep failures a player can cause in `Result` or `Optional`. Check the behaviour with a fake variant in tests kept outside the repository, and write a report for me that explains the code simply and points out every place where it differs from the diagram, so I can correct it."
- **Result obtained:**
  - `GameEngine`: plays a turn with the rules, scores it, and notifies listeners of the turn's events, adding `GameOver` when the game ends and `MoveWasRejected` when the rules reject a move.
  - `GameSession` with the State pattern (`PlayingPhase`, `PausedPhase`, `FinishedPhase`): paused time never counts, and a finished game cannot be played, paused or resumed. Undo, redo and the stopwatch are offered only when the variant has them; undo and redo use snapshots kept by `MoveHistory` (Memento), limited by `UndoPolicy` (`UnlimitedUndo`, `LimitedUndo`): how many moves back and how many times per game. When the game ends the session keeps its `GameResult`, with stars from the variant's `IStarRating`.
  - `GameVariantFactory` (Abstract Factory): every session gets fresh rules, piece source and seeded randomness.
  - `SeededRandomSource`: the project's own generator (xorshift32, Marsaglia 2003), so the same seed gives the same numbers on the phone, on the web and with any Dart version. Its seed continues the sequence: `GameSession.seedToContinue()` is what "continue game" saves, so a continued game gets the same random numbers.
  - Format and analysis clean. Checked with 61 new tests on a fake variant, kept outside the repository, run both on the Dart VM and compiled to JavaScript.
- **Modifications made by the team:** After review, the team decided that undoing and redoing count as moves, asked for the project's own deterministic seeded generator (`xorshift32`) instead of Dart's `Random`, required "continue game" to persist the RNG seed so reopening cannot alter upcoming pieces, and limited Hexa Merge to one persisted undo per game.
- **Lessons learned / limitations found:** Standard library RNG implementations are not guaranteed identical across Dart/JS targets; owning a deterministic `SeededRandomSource` made replay, continue-game equivalence, and cross-platform tests completely reproducible.
- **Related commits / PR:** [#11](https://github.com/hexablock-grupo2/hexablock-app/pull/11)

#### Entry 014 — Reusable piece sources, scoring bonus and progress models (client)

- **Date:** 2026-12-02
- **Task / problem:** Finish the generic engine's reusable implementations, so the variants only write what is their own: where pieces come from, a scoring variation and how a finished game becomes the player's progress.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Continue with the next pull request: the reusable implementations of class diagram v3 that the variants share, namely the random and fixed piece sources, the bonus multiplier scoring and the two progress models. Before starting, tell me how much of the domain layer is left. Follow the diagram, keep failures in the type, check the behaviour with tests kept outside the repository, and write me an easy report that points out where the code differs from the diagram."
- **Result obtained:**
  - `RandomPieceSource` (draws forever; repeating a candidate makes it more likely) and `FixedPieceSource` (a level's pieces, in order, once each).
  - `BonusMultiplierScoring`, a Decorator over any scoring policy.
  - `HighScoreProgressModel` (best score) and `LevelsProgressModel` (completed levels with the best score and stars of each; opens a level when the previous one is completed).
  - Format and analysis clean. Checked with 24 new tests kept outside the repository, run both on the Dart VM and compiled to JavaScript.
- **Modifications made by the team:** After review, the team confirmed that Hexa Sort stores no stars (matching the statement) and that Hexa Merge uses the standard 90% `2` / 10% `4` tile distribution configured in its factory.
- **Lessons learned / limitations found:** Factoring piece sources, `BonusMultiplierScoring`, and progress models into reusable engine components kept each concrete variant minimal and prevented copy-pasted boilerplate.
- **Related commits / PR:** [#12](https://github.com/hexablock-grupo2/hexablock-app/pull/12)

#### Entry 015 — Hexa Merge, the first variant, and the generic slider (client)

- **Date:** 2026-12-02
- **Task / problem:** Build the first variant as an instance of the generic engine, in the new `hexa_variants` package, and the generic slider it needs, so the team can check that a variant only writes what is its own.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Start Hexa Merge, the first variant, following class diagram v3 and the decisions already taken: an endless game with no victory, new tiles of 2 or 4 in the 2048 proportion, and one undo per game. Create the variants package next to the engine, put the generic slider in the engine, keep failures in the type, check everything with tests kept outside the repository, and write me an easy report that points out where the code differs from the diagram."
- **Result obtained:**
  - `hexa_variants`, a pure Dart package that depends on the engine, never the other way round, with one folder per variant.
  - In the engine: `MergeSlider<TCell extends IMergeable<TCell>>`, which slides and merges any mergeable cell (a cell merges at most once per slide, the pair closest to the edge first), with `SlideOutcome` and `CellMerge`.
  - Hexa Merge: `NumberTile`, `Slide`, `MergeState`, `MergeRules` (a slide must change the board; then a new tile appears; the game is lost when nothing can move), `MergeScoring` (sum of merges), the events `TileMerged` and `TileSpawned`, and `HexaMergeFactory` (radius 2, a 4 one time in ten, one undo per game).
  - Format and analysis clean. Checked with 24 new tests kept outside the repository (8 for the slider with a fake cell, 16 for Hexa Merge, including whole games played out with a seed), run both on the Dart VM and compiled to JavaScript.
- **Modifications made by the team:** Reviewed PR #13 against class diagram v3 and the bounded `IMergeable<T>` requirement; confirmed that `MergeSlider<TCell extends IMergeable<TCell>>` stays generic in `hexa_engine` while `NumberTile` and `MergeRules` live in `hexa_variants`.
- **Lessons learned / limitations found:** Implementing the first concrete variant validated the generic engine boundaries in practice and confirmed that Dart's `int` needed a value-object wrapper (`NumberTile`) to satisfy `IMergeable<T>`.
- **Related commits / PR:** [#13](https://github.com/hexablock-grupo2/hexablock-app/pull/13)

#### Entry 017 — Hexa Lines (client)

- **Date:** 2026-12-03
- **Task / problem:** Build the second variant, Hexa Lines, as another instance of the generic engine, and the colours shared by the variants.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Continue with Hexa Lines, following class diagram v3, the statement (§1.1) and the decisions already taken: a tray that shrinks as pieces are placed, all full lines on the three axes cleared at once, an endless game, and the team's scoring formula. Keep failures in the type, check everything with tests kept outside the repository, and write me an easy report that points out where the code differs from the diagram."
- **Result obtained:**
  - `TileColor`, the project's colours, in the variants package (only Lines and Sort use colours).
  - Hexa Lines: `ColoredPiece`, `PlacePiece`, `LinesState`, `LinesRules` (fits on free cells, removes every full line at once, new tray when empty, lost when nothing fits), `LinesScoring` (placed cells plus cleared cells × 10 × combo and streak multiplier), the events `PiecePlaced` and `LineCleared`, and `HexaLinesFactory` (radius 4 and a catalog of 16 shapes of 1 to 5 cells in every colour).
  - Format and analysis clean. Checked with 22 new tests kept outside the repository, including whole games played out with a seed, run both on the Dart VM and compiled to JavaScript.
- **Modifications made by the team:** Reviewed `TileColor` placement in `hexa_variants` and verified the simultaneous multi-axis clearing and combo/streak scoring formula against `docs/SCORING.md` before merging PR #14.
- **Lessons learned / limitations found:** Adding the second variant required zero edits to `hexa_engine`, proving the generic `HexBoard`, `GameRulesTemplate`, and `GameVariantFactory` abstractions worked as intended.
- **Related commits / PR:** [#14](https://github.com/hexablock-grupo2/hexablock-app/pull/14)

#### Entry 018 — Hexa Sort (client)

- **Date:** 2026-12-03
- **Task / problem:** Build the third variant, Hexa Sort, the first one with levels, as another instance of the generic engine.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Continue with Hexa Sort, following class diagram v3, the statement (§1.3) and the team's decisions: ten chips of one colour leave the board and count as a goal, and chips move towards the stack with the most of that colour. Build its levels with a builder that checks the data, keep failures in the type, check everything with tests kept outside the repository, and write me an easy report that points out where the code differs from the diagram."
- **Result obtained:**
  - Hexa Sort: `ColorStack`, `PlaceStack`, `SortState`, `SortRules` (place on an empty cell; the cascade; ten chips complete a goal; won when the goals are met, lost when the board is full), `SortScoring` (a point per moved chip and 50 per completed stack), `SortStackSource`, the events `StackMerged` and `StackCompleted`, `SortLevel` with `SortLevelBuilder` (Builder, answers `Result<SortLevel, InvalidLevel>`), and `HexaSortFactory`.
  - `InvalidLevel`, shared by the variants with levels.
  - In the engine: `HexBoard.cells()`, a fourth traversal over every cell (Iterator), and `RandomEmptyCellPicker`, which picks a random empty cell for any variant that adds pieces by itself. Hexa Merge, Hexa Lines and Hexa Sort now walk the board with its iterators directly, stopping as soon as they know the answer.
  - Format and analysis clean. Checked with 27 new tests (23 for Hexa Sort, 4 for the new traversal and the picker) kept outside the repository, including whole games played out with a seed, run both on the Dart VM and compiled to JavaScript.
- **Modifications made by the team:** After review, the team noticed that a shared helper turned the board's iterators into lists, hiding the Iterator pattern, and asked to walk the board with the iterators directly; it also asked to move `RandomEmptyCellPicker` from Hexa Merge to `hexa_engine` for reuse, and confirmed the Sort cascade and scoring rules.
- **Lessons learned / limitations found:** Reviewing generated code closely caught an abstraction leak (converting iterators into lists unnecessarily) and revealed an opportunity to lift a reusable helper (`RandomEmptyCellPicker`) into the shared engine.
- **Related commits / PR:** [#15](https://github.com/hexablock-grupo2/hexablock-app/pull/15)

#### Entry 019 — Hexa Fit, the last variant (client)

- **Date:** 2026-12-03
- **Task / problem:** Build the fourth and last variant, Hexa Fit, as another instance of the generic engine, which completes the domain layer.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Continue with Hexa Fit, following class diagram v3 and the statement (§1.2): levels with a figure and a fixed set of pieces, placing, removing and turning pieces, victory when the figure is covered, no defeat, unlimited undo and redo, and stars for few moves and little time. Ask me before deciding anything the diagram and the statement leave open. Keep failures in the type, check everything with tests kept outside the repository, and write me an easy report that points out where the code differs from the diagram."
- **Result obtained:**
  - Hexa Fit: `PieceId`, `FitPiece` (turning it answers the same piece with its shape turned), `RotationDirection`, `FitMove` with `PlaceFitPiece`, `RemoveFitPiece` and `RotateFitPiece`, `FitState` (the figure and the pieces as they are turned now), `FitRules` (a piece fits only inside the figure on free cells; it is turned only while off the figure; won when the figure is covered; no defeat), `FitStarRating` (one star for finishing, one for few moves, one for little time), the events `FitPiecePlaced` and `FitPieceRemoved`, `FitLevel` with `FitLevelBuilder` (Builder, answers `Result<FitLevel, InvalidLevel>`), `StarThresholds` and `HexaFitFactory` (unlimited undo, redo, a stopwatch and no scoring policy).
  - In the engine: points became optional, like stars. A factory gives a scoring policy only if its variant gives points, and the score of a game, of a level and the best score are an `Optional<Score>`, so "no points" is never written as zero.
  - Format and analysis clean. Checked with 30 new tests kept outside the repository (25 for Hexa Fit, 5 for optional points), including whole games with turns, undo, redo and a pause, run both on the Dart VM and compiled to JavaScript.
- **Modifications made by the team:** The team initially removed dummy zero-scoring (`FitScoring`) so points became optional in the engine (later revised in Entry 026 when Hexa Fit received real points for leaderboard ranking), promoted piece rotation to an explicit `RotateFitPiece` move stored in `FitState`, and dropped redundant piece-position tracking already held by `HexBoard`.
- **Lessons learned / limitations found:** Having the fourth variant introduce non-hexagonal `FigureShape` boards and piece rotation without modifying `GameEngine` or `GameSession` confirmed the strength of the Strategy + Abstract Factory design.
- **Related commits / PR:** [#16](https://github.com/hexablock-grupo2/hexablock-app/pull/16)

#### Entry 020 — Class diagram v4 and the `IBoardShape` interface (client)

- **Date:** 2026-12-03
- **Task / problem:** With the whole domain layer coded, bring the class diagram back in line with the code: apply the observations collected while coding pull requests #7 to #16, and show only the four Clean Architecture layers.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "The domain layer is done: update the class diagram with every observation we collected while coding it. Remove the extra band for the common helpers, because a Clean Architecture diagram must show only its four layers; the professor said in class that utility generics such as `Optional` and `Result` need not be drawn. Check that the diagram and the code match in both directions, and tell me which choices you made while drawing it."
- **Result obtained:**
  - Class diagram v4, with the observations applied: traversals and undo that answer `Optional` and `Result` instead of throwing; the seed saved to continue a game; one undo per game in Hexa Merge; optional points, like stars; Hexa Fit with turning as a move; and the new classes `CellIterator`, `RandomEmptyCellPicker`, `SlideOutcome`, `CellMerge` and `RotationDirection`. The layer 3 data that saves and shows a game follows (seed, undos, optional score).
  - Only the four layers: the "Common helpers" band is gone, and `Optional` and `Result` appear only in signatures.
  - The diagram and the code match in both directions: the 113 domain classes of the diagram exist in the code, and no public class of the code is missing from the diagram. A layout with fewer crossings (about 424 instead of 458) and a narrower picture.
  - `BoardShape` renamed to `IBoardShape`, following the project's convention for interfaces. No behaviour changes.
- **Modifications made by the team:** The team decided not to draw utility generics (`Optional`, `Result`), following the professor's guidance, and renamed `BoardShape` to `IBoardShape` for naming consistency.
- **Lessons learned / limitations found:** Reconciling the diagram against the finished domain layer caught small naming drift (`BoardShape` vs `IBoardShape`) immediately and proved the value of keeping diagram updates close to code milestones.
- **Related commits / PR:** [#17](https://github.com/hexablock-grupo2/hexablock-app/pull/17)

#### Entry 021 — Layer 2 contracts: ports, commands and responses (client)

- **Date:** 2026-12-03
- **Task / problem:** Start layer 2 (Use Cases) in a new pure Dart package, with everything the use cases need before any of them is written: the error type, the input and output ports, the commands and queries, and the responses.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Build layer 2 of the client as a new pure Dart package that depends only on the engine: generic use cases that never name a variant, ports for everything outside (storage, network, sound, time, logs), and failures in the type (`Result` for errors, `Optional` for a normal absence, no nullable types). Use cases must return immutable values, never the game session or the progress. Before writing code, propose who records the result when a game ends, since today the game screen decides it. Split the work into three pull requests, starting with the contracts, and log every difference with the class diagram instead of changing it."
- **Result obtained:**
  - New package `hexa_application`: `AppError`; the two input ports, `ICommandService<TCommand, TResponse>` and `IQueryService<TQuery, TResult>`; twelve output ports (game session, factory provider, progress, levels, settings, auth tokens, remote progress, leaderboards, auth, audio, clock and logger); fifteen commands and queries; and the responses `ActiveGameResponse`, `LevelSlot`, `LeaderboardEntry` and `AuthTokens`, plus `LevelRef` and `UserSettings`.
  - The game commands answer with the game as it is after the command, including its result when that command ended it. Having no saved game is an empty `Optional`, not an error.
  - Format and analysis clean, and an import check that allows only the engine, the common helpers and `meta`. Checked with 8 tests kept outside the repository, together with in-memory fakes of the twelve output ports that the next pull requests reuse, run both on the Dart VM and compiled to JavaScript.
- **Modifications made by the team:** The team decided that the move ending a game records progress and deletes the active save automatically (rather than leaving that orchestration to UI screens), made game commands return the updated state + final result, and split sound-effects mute from music mute.
- **Lessons learned / limitations found:** Designing Layer 2 ports and immutable responses before implementing adapters prevented UI screens from leaking orchestration responsibilities or holding mutable `GameSession` references.
- **Related commits / PR:** [#18](https://github.com/hexablock-grupo2/hexablock-app/pull/18)

#### Entry 022 — Layer 2 game use cases (client)

- **Date:** 2026-12-03
- **Task / problem:** Write the use cases that play a game (start, move, undo, redo, pause and the active game) once for the four variants, and record a finished game in the progress without leaving that decision to the game screen.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Write the six game use cases on top of the layer 2 contracts. They must be generic, never name a variant, take the time from the clock port and answer with the game as immutable values. When a move ends the game, record the result in the progress first and only then delete the saved game, through an internal step that no screen can call. A restored game starts paused. Test them with real games of a fake variant, a fixed clock and a fixed seed, and report every difference with the class diagram."
- **Result obtained:**
  - `FinishedGameRecorder`: saves a game that goes on; for a finished game, records the result with the variant's progress model and then deletes the saved game. If recording fails, nothing is deleted and sending the same move again retries it.
  - `StartGameUseCase` (seed taken from the clock), `ApplyMoveUseCase`, `UndoMoveUseCase`, `RedoMoveUseCase`, `SetPausedUseCase` and `GetActiveGameUseCase`. A request the game refuses fails with the engine's reason as the error code; without a saved game, every game command fails with `no-active-game`.
  - Format and analysis clean, and the dependency checks pass. Checked with 18 new tests kept outside the repository (26 in total), with a fake repository that keeps the game in memory and can simulate reopening the app, run both on the Dart VM and compiled to JavaScript.
- **Modifications made by the team:** The team chose an internal `FinishedGameRecorder` step over use-case chaining, pointed out on review that `redo` can never finish a game so it skips recording, required retry safety if saving progress fails, and requested a unified storage-error code for UI warnings.
- **Lessons learned / limitations found:** Careful review of failure paths ("what if saving progress fails before deleting the active game?") prevented data loss and showed why AI-generated happy paths must always be stress-tested against crash scenarios.
- **Related commits / PR:** [#19](https://github.com/hexablock-grupo2/hexablock-app/pull/19)

#### Entry 023 — Layer 2 progress, account and settings use cases (client)

- **Date:** 2026-12-08
- **Task / problem:** Write the remaining use cases of layer 2: syncing progress and leaderboards, reading the leaderboard and the level selection, logging in, registering, and the player's settings, which completes the layer.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Write the progress, leaderboard, level, account and settings use cases on top of the layer 2 contracts, following the class diagram. Keep them generic, put every failure in the type, and never lose progress: merge the device and the account keeping the best of both, and save on the device first. Sound effects and music are muted separately. Test them with in-memory fakes and report every difference with the class diagram."
- **Result obtained:**
  - `SyncProgressUseCase` (merges the device and the account, keeping the best of both, and saves on the device before sending), `SyncLeaderboardUseCase`, `GetLeaderboardUseCase` and `GetLevelSelectionUseCase` (downloads new levels when it can, then lists them in play order with the variant's unlock policy).
  - `LoginUseCase`, `RegisterUserUseCase`, `ChangeLanguageUseCase`, `SetSoundMutedUseCase` and `SetMusicMutedUseCase` (save the setting first, then apply it), plus `GetUserSettingsUseCase`, so the settings screen can show the current values.
  - Format and analysis clean, and the dependency checks pass. Checked with 17 new tests kept outside the repository (46 in total), run both on the Dart VM and compiled to JavaScript. A missing piece for the next layer was found and logged: the player's progress cannot list its levels, so it cannot be saved or sent whole yet.
- **Modifications made by the team:** Confirmed separate sound/music mute commands, reviewed the local-first merge strategy in `SyncProgressUseCase` so offline progress is never lost, and noted the missing `PlayerProgress.levels()` accessor needed by Layer 3.
- **Lessons learned / limitations found:** Writing Layer 2 use cases with in-memory port fakes exposed a missing domain accessor (`PlayerProgress.levels()`) before any storage or HTTP adapter code had been written.
- **Related commits / PR:** [#20](https://github.com/hexablock-grupo2/hexablock-app/pull/20)

#### Entry 024 — Layer 3 aspects: logging and error handling (client)

- **Date:** 2026-12-08
- **Task / problem:** Start layer 3 (Interface Adapters) as its own package, and decide which cross-cutting concerns the client really needs as aspects over the generic use cases.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Before writing layer 3, re-read the statement's AOP section, chapters 9 and 10 of Seemann and van Deursen, and the class books, and check each of the five backend aspects against the client's 16 use cases: keep only those that do a real job on the device. Implement them as generic decorators over the two input ports, with the same names and shape as the backend, in a new layer 3 package whose pubspec is the dependency rule of the layer. Test them outside the repository and report every difference with the class diagram."
- **Result obtained:**
  - New package `packages/hexa_adapters` (pure Dart for now), with its README.
  - `LoggingDecorator` (input, output and duration of any use case; with `ActiveGameLogFormatter`, the board after each move, for any variant) and `ErrorHandlingDecorator` (an unexpected exception becomes an `AppError` and is logged; a network failure is retried only where repeating is safe). Each one implements both input ports.
  - `AdapterErrors`: the `network-unavailable` and `unexpected` failures.
  - Format and analysis clean, and the dependency checks pass. Checked with 14 tests kept outside the repository, run both on the Dart VM and compiled to JavaScript.
- **Modifications made by the team:** The team first chose the same five aspects as the backend, then, after reviewing the sources with the AI, kept two in the client: the duration in the log covers metrics, a gateway without a token already refuses to send, and the leaderboard cache pays off on the server. The team also decided that the whole of layer 3 lives in its own package. Reviewing the code, the team rejected a private `Object?` in the logging decorator, replaced with `Optional` as in the rest of the project, and found the half-second wait between retries too short for a phone to recover its connection, so it is now two seconds.
- **Lessons learned / limitations found:** Re-checking every aspect against real client needs avoided cargo-culting server-only concerns (auth/cache decorators) onto the mobile client, and two uniform Layer 2 ports (`ICommandService`, `IQueryService`) let two generic decorators cover all use cases without an AOP library.
- **Related commits / PR:** #21

#### Entry 025 — Layer 3 storage: saving progress, settings, games and tokens (client)

- **Date:** 2026-12-09
- **Task / problem:** Keep the player's progress, the settings, the game in progress and the login tokens on the device, with one implementation for the four variants.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Implement the storage adapters of layer 3 following the class diagram: keep the repositories in this layer but free of Flutter, behind a small storage interface that layer 4 implements, answer every failure in the type, and make sure that a game continued after closing the app goes on exactly as if it had never been closed, for the four variants, with no condition on the variant. Test outside the repository and report every difference with the class diagram."
- **Result obtained:**
  - `LocalProgressRepository`, `LocalSettingsRepository`, `LocalGameSessionRepository` (generic) and `SecureAuthTokenRepository`, which save through `IKeyValueStore` (the tokens, only through `ISecureKeyValueStore`). The layer stays pure Dart and the CI does not change.
  - `IStateSerializer` with one serializer per variant, `ProgressDto` (the same JSON as the backend) and `SavedGameDto`.
  - In the engine, `PlayerProgress.levels()` and `GameSession.levelId()`, without which neither the progress nor a game played in levels could be saved.
  - Format and analysis clean. Checked with 45 tests kept outside the repository, run both on the Dart VM and compiled to JavaScript; for each variant, one plays a game, closes and reopens the app, and compares every following move with the game that was never closed. Deliberate faults put in the code (dropping the seed, the undos, the played time or the level) make the tests fail; one fault that they first missed, the streak of Hexa Lines, led to a new test.
- **Modifications made by the team:** In the first version, as in the class diagram, the repositories used `shared_preferences` and `flutter_secure_storage` directly, which tied layer 3 to Flutter and made a new CI job necessary. The team rejected it, because the dependency of layer 3 pointed outwards, to a concrete class of layer 4 (Dependency Rule and Dependency Inversion), and the interface was added. Asking about the risk of saving the tokens unencrypted by mistake, the team also chose to have the compiler prevent it, with a separate type for the secure store. The team also decided that the progress lists its levels only to save or send it.
- **Lessons learned / limitations found:** Keeping `hexa_adapters` pure Dart behind `IKeyValueStore` and a distinct `ISecureKeyValueStore` prevented Flutter plugins from leaking into Layer 3 and made accidental unencrypted token storage a compile-time error. Mutation checks (deliberately dropping seed/streak) proved which invariants the tests actually covered.
- **Related commits / PR:** #22

#### Entry 026 — Points for every game, and stars from the points (engine and Hexa Fit)

- **Date:** 2026-12-09
- **Task / problem:** Hexa Fit gave stars but no points, so its leaderboard could only rank by stars, at most three per level, and almost every player would tie. Points were also optional in the whole engine only because of it.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** "Instead of telling games with points from games with stars, give every game points and let the games with stars turn their points into stars. Tell me first how much would change in each layer, keeping SOLID and using the design patterns that really apply. Do not change the level files or when each star is earned, and test it outside the repository."
- **Result obtained:**
  - `FitScoring`, the points of a finished level (Strategy), and `ScoreStarRating` in the engine, which turns points into stars for any variant (Strategy). `HexaFitFactory` picks both (Abstract Factory). `FitStarRating` is gone.
  - In the engine, the scoring policy is no longer optional and neither are the points of a game. A policy now receives how the game was played (`PlayStats`) and the end of the game as an event, which Hexa Fit needs. Layer 2 does not change.
  - The formula, with an example, in `docs/SCORING.md`.
  - Format and analysis clean. Checked with 343 tests kept outside the repository, run both on the Dart VM and compiled to JavaScript; one of them checks, for 2420 combinations of moves and time, that the stars are exactly the ones the old rule gave.
- **Modifications made by the team:** The team initiated unifying scoring across all four variants (`FitScoring` + generic `ScoreStarRating`) so Hexa Fit has meaningful numeric scores instead of optional points everywhere, and decided bonus multipliers should affect star thresholds consistently.
- **Lessons learned / limitations found:** Revisiting an earlier design choice once leaderboard constraints became concrete simplified the entire engine (`Optional<Score>` removed) without breaking Layer 2 or any level file.
- **Related commits / PR:** #22

#### Entry 051a — Vercel web deployment and production auto-deploy workflow (client)

- **Date:** 2026-12-10 to 2026-12-12
- **Task / problem:** Deploy the Flutter web build to Vercel connected to the hosted `hexablock-api` (`https://hexablock-api.vercel.app`) with automatic production deploys on `main`, while verifying that zero Clean Architecture or SOLID rules were affected.
- **Tool and model:** Antigravity (VS Code), Gemini 4 Hydrogen (high).
- **Prompt (literal or faithful paraphrase):** Deploy both repositories on Vercel so they are fully functional, check whether the deployment setup affects Clean Architecture, SOLID principles, or the statement's rules, and verify the live app and merged PRs (#43, #45, #47).
- **Result obtained:**
  - Added `.github/workflows/deploy-vercel.yml` building `flutter build web --release --dart-define=API_BASE_URL=https://hexablock-api.vercel.app` and deploying to `https://hexablock-app.vercel.app` on every push to `main`.
  - Documented the hosted web demo URL in `README.md` while keeping Android APK as the primary target.
  - Verified the live deployment in a real browser and confirmed zero modifications to `packages/` or any architecture layer.
- **Modifications made by the team:** Configured the Vercel project and repository secrets (`VERCEL_TOKEN`, org/project IDs), reviewed and approved PRs #43, #45, and #47 against Clean Architecture and SOLID rules, and verified live online flows in the browser.
- **Lessons learned / limitations found:** Handling deployment purely via CI workflow and `--dart-define=API_BASE_URL` kept all hosting details outside the Dart codebase, and testing the live Vercel preview immediately revealed subtle UX issues (theme chip checkmark visibility and understated unlock notifications) addressed in Entry 052.
- **Related commits / PR:** [#44](https://github.com/hexablock-grupo2/hexablock-app/pull/44) (plus reviews/merges of [#43](https://github.com/hexablock-grupo2/hexablock-app/pull/43), [#45](https://github.com/hexablock-grupo2/hexablock-app/pull/45), [#47](https://github.com/hexablock-grupo2/hexablock-app/pull/47)).

#### Entry 052 — Welcome quick actions, padlock/confetti unlock celebration, interactive core class diagram and final docs cleanup (client)

- **Date:** 2026-12-13
- **Task / problem:** Address final pre-presentation UX and documentation gaps: add Sign in, Register, and Settings buttons to the Welcome screen, replace the subtle theme-unlock toast with an eye-catching animated unlocking-padlock + confetti overlay, fix the invisible theme selection checkmark in Settings, rebuild the unreadable 400-class diagram into a focused interactive Core Architecture Class Diagram with full attributes/methods/return types and click-to-highlight direct relations, and clear all remaining documentation `TODO`s without removing mandatory §7.2 fields.
- **Tool and model:** Antigravity (VS Code), Gemini 4 Hydrogen (high).
- **Prompt (literal or faithful paraphrase):** "Add register, login, and settings buttons to the initial screen without changing much; make the theme unlock message much more noticeable and animated (confetti or an unlocking lock); fix or remove the theme selection checkmark that disappears on some themes; build an interactive core class diagram showing attributes, methods, and return types where clicking a class highlights its direct relations (omitting composition root and low-level UI); and clean up all documentation TODOs for the presentation while respecting every requirement of `enunciado.md`."
- **Result obtained:**
  - Layer 4 UI polish (zero changes to `packages/`): added `onLogin`, `onRegister` (online-only), and `onSettings` buttons to `WelcomeScreen` + `LoginScreen(initialRegister: ...)`; added `AlertLayerState.celebrate` with custom-painted `_UnlockPadlockPainter`, `ConfettiPainter`, `win` sound, haptic feedback, and reduced-motion support; removed overlapping ChoiceChip checkmark (`showCheckmark: false`) in `SettingsScreen`. All 1,173 Flutter app tests pass (3,033 total).
  - Complete Core Architecture Class Diagram (`docs/diagrams/img/class-diagram.svg`, `src/class-model.mjs`, `src/class-diagram.puml`): 190 classes and 342 relations covering all 13 design patterns (interfaces + concrete implementations), AOP decorators and pipeline, all 26 Layer 2 use cases and ports, Layer 3 view models/modules/repositories/gateways/audio/levels, and high-level Layer 4 screens/platform adapters (verified against real Dart signatures with zero member mismatches), while preserving all 17 detailed split `class-*.svg` sheets; upgraded `docs/diagrams/viewer.html` with click-to-highlight direct relations (blue outgoing, green incoming), an interactive inspector drawer, layer filters (`L4`–`L1`), and a **Design Pattern & AOP** highlight selector.
  - Accepted ADR-0001 to ADR-0005 (`MDiSc, manu-neg, marid29`), embedded all 3 §4 diagrams and mandatory Abstract Factory / Strategy snippets in `README.md`, cleared CC0 verification warnings in `THIRD_PARTY_NOTICES.md`, incorporated Nov 25–26 early design entries (`000a`–`000c`), and completed every remaining `AI_USAGE.md` team reflection.
- **Modifications made by the team:** Specified the exact UX improvements from live testing, directed removing low-level widgets/composition root from the class diagram for defense readability, and required preserving all mandatory §7.2 `AI_USAGE.md` sections while eliminating every `TODO` placeholder.
- **Lessons learned / limitations found:** Running `check-model.mjs` against the focused 85-class model caught ~15 subtle method-name mismatches (e.g. `HexBoard.put` vs `set`, `IStateSerializer.toJson/fromJson` vs `write/read`) immediately, guaranteeing every single box shown during the live presentation matches real Dart code verbatim.
- **Related commits / PR:** Branch `feat/welcome-and-unlock-polish` (PR opened for final pre-presentation merge).

---

### marid29

#### Entry 001 — Frontend kickoff plan and step 0 ADRs (client)

- **Date:** 2026-11-28
- **Task / problem:** Before starting the Flutter frontend on `feat/frontend`, assess what was already defined versus missing (repo, statement, agentic guide, class plan, v0 diagrams viewer). Propose a step-by-step frontend plan based on the statement's visual mockups rather than a generic UI, then draft the step 0 architecture decisions as ADRs.
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):**
  1. "Read CLAUDE.md, `.claude/` and `docs/`, plus the statement PDF, the agentic development guide, the class plan PDF and `diagrams-viewer.html`. Give a short summary of what is defined versus missing, and propose a step-by-step plan to start the frontend, avoiding a generic interface and using the statement's reference instead, while respecting the project rules. Do not edit files yet."
  2. "Use ChangeNotifier and the v0 model as the base. First show me what the `origin/chore/add-agent-team` branch contains without merging it. Then start step 0. If ChangeNotifier conflicts with the Clean Architecture dependency rule, explain it in the ADR and propose the solution. Leave the ADRs as Proposed and show them to me before committing."
  3. "Commit with docs(adr): ..., do not push yet. Do not change the status; leave them Proposed because the team has not reviewed them."
- **Result obtained:**
  - Gap summary: no code, CLAUDE.md stack/commands/layer mapping still blank, no ADRs, empty `docs/specs/` and `docs/diagrams/`, and the v0 class model (209 classes) lives outside the repo, marked as an unapproved draft.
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

#### Entry 002 — Flutter project scaffold (client)

- **Date:** 2026-11-28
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

#### Entry 003 — Layer dependency guard for the adapters layer (client)

- **Date:** 2026-11-28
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

#### Entry 004 — Remaining frontend screens with fake data (client)

- **Date:** 2026-11-28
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

#### Entry 005 — View models aligned with the v0 class model (client)

- **Date:** 2026-11-28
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

#### Entry 016 — Review fixes: Hexa Merge tray and one-hop repositories (client)

- **Date:** 2026-12-02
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

#### Entry 051b — Welcome flow, Light/Dark themes and milestone theme unlocks (client)

- **Date:** 2026-12-12
- **Task / problem:** Add an introductory Welcome screen before the variant hub, support both Dark and Light default themes, add variant-milestone theme unlocks (`Paper`, `Neon`, `Candy`, `Pixel`), and refine hexagon tile rendering for a cleaner faceted look.
- **Tool and model:** Antigravity (VS Code), Gemini 4 Hydrogen (high).
- **Prompt (literal or faithful paraphrase):** Implement a Welcome entry screen, default Light and Dark themes, unlockable extra themes tied to variant milestones following Clean Architecture and Open/Closed boundaries, clean faceted hex tile rendering, and update repository documentation.
- **Result obtained:**
  - Layer 2 (`GetAvailableThemesUseCase`, `CheckThemeUnlocksUseCase`, `IThemeUnlockRepository`), Layer 3 (`LocalThemeUnlockRepository`, `SettingsViewModel` theme availability), and Layer 4 (`WelcomeScreen`, `HexaTheme.light`, milestone unlock rules in `variants.dart`, live unlock alerts, faceted hex styling).
  - Updated unit, widget, and architecture tests (`theme_rule_test.dart`, `app_dependency_rule_test.dart`) plus README and `AI_USAGE.md`.
- **Modifications made by the team:** Verified milestone unlock rules stay in the composition root (`lib/frameworks/di/variants.dart`) with zero variant or theme conditionals leaking into inner layers, tested the welcome flow and unlock behavior on the Android emulator, and resolved Windows path compatibility issues before merging PR #47.
- **Lessons learned / limitations found:** Running the unlock flow in a real emulator caught a duplicated theme toggle bar and missing live-score alerts in Hexa Lines (`FinishedGameRecorder` persists only on game over) that static tests did not surface.
- **Related commits / PR:** [#47](https://github.com/hexablock-grupo2/hexablock-app/pull/47).

---

### manu-neg

#### Entry 027 — Flutter app shell, and the CI that requires tests and coverage (client)

- **Date:** 2026-12-10
- **Task / problem:** The repository had five Dart packages but no runnable Flutter app, and CI ran format and analysis for the packages without requiring tests. Add the app shell of layer 4 (platform folders, theme, localization, the app widget with a placeholder home) ported from the archived `feat/frontend` branch, a CI check that builds it, and make tests mandatory in every package with a coverage gate.
- **Tool and model:** Claude Code. Orchestrator: Claude Opus 5.5 (`claude-opus-5-5`). Two developer sub-agents (the shell and the CI gates) and two independent read-only quality-control sub-agents: Claude Sonnet 5.5 (`claude-sonnet-5-5`), effort high.
- **Prompt (literal or faithful paraphrase):**
  - Owner, literal: "Can you read the hexablock app implementation instructions and proceed? Keep in mind that it hasnt been merged to main yet but feel free to ask the other session about it. Use /orchestrate if needed and at the end /ai-usage-entry". While leaving: "Ill have to leave for a while so do either take simple decisions and if they are very important have them in a batch for me when i return. Finally, do all non-blocking work that you can and put the summary in the html file." On tests, answered through another session (recorded in the log, not literal): the goal is enough coverage that the game is not buggy.
  - AI-written brief (the orchestrator's instruction to the sub-agents, paraphrased from the session log, not the owner's prompt): port only the shell from `feat/frontend` (android, ios, l10n, theme, the app widget), keeping the co-author trailer of the original commits; add a web platform, a root `pubspec.yaml` with path dependencies on the five packages and a `flutter-app` workflow. For the CI: one matrix job per package, fail a package that has no tests, a coverage gate of the target minus 5, and a final `dart-packages` job that can become the required check.
- **Result obtained:**
  - Shell ([#27](https://github.com/hexablock-grupo2/hexablock-app/pull/27)): Android and iOS folders, `web/`, root `pubspec.yaml` with path dependencies, `analysis_options.yaml` (`depend_on_referenced_packages` as an error; `packages/**` excluded because the package job covers them), `l10n.yaml`, `HexaTheme`, Spanish and English ARB files with the generated code committed, and `HexaBlockApp` with a placeholder home. `INTERNET` was added to the main Android manifest, because the debug manifest already has it and so a debug build cannot prove the release one. The decision to port only the shell, to keep the PR reviewable, was the orchestrator's. Screens, view models, fakes, the painter and the old architecture test were left out on purpose. The six `feat/frontend` entries of `AI_USAGE.md` were inserted and `marid29` kept in "Used by".
  - `.github/workflows/flutter-app.yml` (Flutter 3.50.2): lockfile check, a check that the generated l10n is up to date, format, `flutter analyze --fatal-infos`, `flutter test`, a web build and a debug APK build with JDK 17. 15 Flutter tests: ARB key parity, locale resolution, theme tokens and shell smoke tests.
  - Incident: the debug APK step failed on the shared runner with HTTP 429 from Maven Central. The first fix, retrying up to three times, did not work; the second, a CI-only Gradle init script plus a mirror in the Android Gradle files, made the run green.
  - CI gates ([#26](https://github.com/hexablock-grupo2/hexablock-app/pull/26)): a matrix with one job per package that fails if the package has no `test/**/*_test.dart`, then runs `dart pub get --enforce-lockfile`, format, `dart analyze --fatal-infos` and `dart test` with coverage, checks the line coverage against a minimum and uploads the report; the final `dart-packages` job waits for the whole matrix. Minimum (target): common 90 (95), engine 85 (90), variants 85 (90), application 80 (85), adapters 75 (80). The `test` dev dependency was added unpinned to every package so that the parallel PRs have identical lockfiles. The PR was red on purpose, because one smoke test per package measures 1.5 to 9 percent, so it had to merge last, after the test PRs. A limit written in the PR: coverage counts only files that the tests load.
  - Audits: shell PASS with 1 major (CI did not build an APK, so the manifest was unchecked; fixed by adding the debug APK step) and 7 minors; missing citations of ADR-0001 and ADR-0002, which did not yet exist in the repository, were replaced by the folder-to-layer mapping in `CLAUDE.md`. CI gates PASS with 8 minors: a missing `.gitignore`, concurrency, the SDK comments and passing the matrix value through an environment variable were fixed.
- **Modifications made by the team:** Reviewed and approved PR #27 (Flutter app shell, l10n, theme tokens, Android manifest, Gradle mirror fix) and PR #26 (per-package CI matrix + coverage gates), merging PR #26 last once the package test suites reached the gates.
- **Lessons learned / limitations found:** A debug APK build only validates compilation and manifest merge (not release shrinking or device runtime), Maven Central rate limits require CI-side mirror resilience, and Dart line coverage only counts files imported by tests—requiring dedicated coverage checks per package.
- **Related commits / PR:** [#27](https://github.com/hexablock-grupo2/hexablock-app/pull/27) (90 files, +4012/-10, 18 commits, approved by MDiSc, merged 2026-12-10 14:13 UTC as a rebase merge; commits `7049844` to `742c4d2` on `main`) and [#26](https://github.com/hexablock-grupo2/hexablock-app/pull/26) (12 files, +235/-33, 6 commits, approved by MDiSc, merged last of the first wave at 14:53 UTC, once its gates passed; commits `a20b8b3`, `a305e12`, `911fbfa`, `0bd69e5`, `a18ec29`, `6d786ba`).

#### Entry 028 — Presentation contracts and the variant module interface (client)

- **Date:** 2026-12-10
- **Task / problem:** The layer 4 screens, the view models and the variants had to be built in parallel, so they needed stable contracts first. Define in layer 3 the presentation contracts (observer, view values, mappers, view model interfaces) and `IVariantModule`, so that a new variant is registered with one line and the generic code never names a game.
- **Tool and model:** Claude Code. Orchestrator: Claude Opus 5.5 (`claude-opus-5-5`). Developer sub-agent and quality-control sub-agent: Claude Opus 5.5, effort high (the engine-design unit, audited on Opus because the contracts are frozen after it).
- **Prompt (literal or faithful paraphrase):** AI-written brief (paraphrased from the session log, not the owner's prompt): implement the presentation contracts in `hexa_adapters` (`IObservable`, `ObservableViewModel`, view values, mapper interfaces, `BoardViewMapper`, `IGameViewModel`, `GameUseCases`, `VariantDescriptor`, `IPlayableVariant`, `PresentationErrors`) and `IVariantModule`. HUD values and messages carry a text key, not a closed enum. Test with a fake cell that belongs to no variant. The contracts are frozen after the audit.
- **Result obtained:**
  - View values (`CellView`, `BoardView`, `PanelView`, `TrayView`, `StatView`, `GameMessageView`, `GameScreenState`), gestures, form values, the three mapper interfaces and `BoardViewMapper`. A HUD value, a tray title or a message carries a text key such as `stat.pieces`, so a new value is a new translation and no code change. Types were reused from the engine and layer 2 instead of copied (`GameOutcome`, `GameResult`, `LevelSlot`, `UserSettings`, `LeaderboardEntry`).
  - `IVariantModule<TCell, TMove extends Object, TState, TPiece>` hands out the descriptor, progress model, serializer, mappers, leaderboard rule, sounds and game factories. `TMove` is bounded because the module returns a gesture-to-move mapper and `Optional<TMove>` needs the bound (documented in the package README).
  - Mistake in the plan, caught by the developer: its dependency table missed two ports that `IVariantModule` needs, so the unit was blocked once. The orchestrator decided to ship `ILevelSource` with `LevelDto` and `ILeaderboardSubmission` with `ResultSubmissionDto` here, as interfaces with field-only DTOs, and to leave JSON and implementations to the later units; the alternative, moving the module interface to a later unit, would have broken the freeze. Also decided by the orchestrator and flagged for the team: `VariantDescriptor.maxStars` is an `Optional<int>`, because the star limits belong to each level; and `IVariantModule.sounds()`, so each variant brings its own event-to-sound rows and a fifth variant needs no edit in the audio code (Open/Closed).
  - 15 tests (the observer including removal and dispose during a notification, value equality, the first game screen state, `BoardViewMapper` with a fake cell). The interfaces and DTOs have no tests of their own; their implementations are tested in later units.
  - Audit: no blocker, 2 majors (the anchor and offset convention of tray shapes was undocumented; views had no `==` and `hashCode`) and minors, all fixed before the freeze: value equality by element, an observer that is safe when a listener removes another or disposes during a notification, `outcome` typed `GameOutcome`. An unmodifiable-copy idea was rejected because it would break `const` constructors, so the shallow immutability is documented.
- **Modifications made by the team:** Reviewed and approved PR #28, confirming `ILevelSource` and `ILeaderboardSubmission` as early interface contracts plus `IVariantModule.sounds()` so adding a fifth variant requires zero edits to shared audio code.
- **Lessons learned / limitations found:** Freezing Layer 3 contracts before parallel screen/adapter development enabled four parallel streams without merge conflicts, though an omitted dependency-table link showed that AI plans still need implementation verification before freeze.
- **Related commits / PR:** [#28](https://github.com/hexablock-grupo2/hexablock-app/pull/28) (32 files, +1677/-7, 8 commits, approved by MDiSc, merged first of the first wave at 14:06 UTC as a rebase merge; commits `92d1117` to `f0bae05` on `main`).

#### Entry 029 — Audio logic in layer 3, and the level files with generated sounds (client)

- **Date:** 2026-12-10
- **Task / problem:** Nothing in the app played sound and there were no level files. Write the sound logic in pure Dart so that a layer 4 player can plug in later (a port for the player, a facade for the two mutes, a table from game events to sound ids, and a way to attach it to every session, new or restored), and add the 25 level files and the audio assets without any licence problem.
- **Tool and model:** Claude Code. Orchestrator: Claude Opus 5.5 (`claude-opus-5-5`). Two developer sub-agents (audio, assets) and two quality-control sub-agents: Claude Sonnet 5.5 (`claude-sonnet-5-5`), effort high.
- **Prompt (literal or faithful paraphrase):** Requirement recorded in the session log as the owner's rule, relayed by another session and not found as a message of this session: sound has to work. AI-written brief (paraphrased from the session log, not the owner's prompt): an `ISoundPlayer` port, an `AudioFacade` that implements `IAudioControl`, an `AudioEventListener` that maps `GameEvent.name()` to a sound id with a table, and a `ListeningGameSessionRepository` decorator that attaches the listener once per session; layer 3 only, no Flutter and no audio plugin. Separately: copy the level files unchanged from the API repository, add the sound effects and a music loop, document third-party material, no Dart code.
- **Result obtained:**
  - Audio ([#35](https://github.com/hexablock-grupo2/hexablock-app/pull/35)): `ISoundPlayer`, `AudioFacade` (Facade: one simple interface over effects, music and the two mutes), `AudioEventListener` (the event-to-sound table is data, so no `switch` on a variant) and `ListeningGameSessionRepository` (Decorator over the game-session repository, because every session passes through it both when it is created and when it is restored, so the listener is attached in one place and once). The engine already notifies listeners of its events, so it is untouched. The facade is the only place that swallows player failures, because `IAudioControl` promises that it cannot fail: a broken device must never break a game. 37 tests (a fake cell, a fixed seed, recording fake players), including one that plays the real event classes of the four variants and checks that they all have a sound. Audit PASS with 1 major and 7 minors; all fixed except a narrower `IEffectPlayer` port, rejected because there is only one consumer.
  - The first audio PR, [#25](https://github.com/hexablock-grupo2/hexablock-app/pull/25), was approved but conflicted with the PR merged before it (both added exports to the same barrel file), so it was closed unmerged and replayed onto `main` as #35 with the same code and tests, both export lists kept and a duplicate dependency commit dropped.
  - Assets ([#29](https://github.com/hexablock-grupo2/hexablock-app/pull/29)): 25 level files (15 Hexa Fit, 10 Hexa Sort) under `assets/levels/<gameId>/`, copied byte for byte from the API repository, which makes the app their source of truth; checked again by blob hash against the API `main`. The plan asked for a CC0 sound pack and none was available, so the 10 effects and a 16 second music loop are original tones produced by a committed script (`tool/generate_sounds.py`, 22050 Hz mono 16-bit WAV), documented in `assets/audio/README.md` and `docs/THIRD_PARTY_NOTICES.md`; the orchestrator flagged that they are legal and explainable but plain, and can be swapped under the same ids with no code change. The music is `loop.wav` and not the planned MP3, because no encoder was installed and adding tools was out of scope. How they were checked: header read back, every effect starts and ends at sample 0, none clips, the loop seam does not click and two runs of the generator give identical files. The `pubspec.yaml` asset lines were left to the app wiring (asset folders are not recursive, so each is listed). Audit PASS with 4 minors, all fixed.
- **Modifications made by the team:** Reviewed and approved PR #35 (`AudioFacade` and `ListeningGameSessionRepository`) and PR #29 (25 level files and deterministic audio generator); kept the clean decorator/facade design and later upgraded the synthetic loop to three CC0 1.0 recorded music tracks in Entry 046.
- **Lessons learned / limitations found:** Wrapping `IGameSessionRepository` with `ListeningGameSessionRepository` ensured every new and restored session automatically received audio listeners in one place; deterministic WAV generation unblocked offline testing until recorded CC0 music replaced the placeholder loop.
- **Related commits / PR:** [#35](https://github.com/hexablock-grupo2/hexablock-app/pull/35) (9 files, +851, approved by MDiSc at 14:24 UTC, merged 14:32 UTC; commits `bade42a`, `6a24e7a` on `main`), which replaced the closed [#25](https://github.com/hexablock-grupo2/hexablock-app/pull/25), and [#29](https://github.com/hexablock-grupo2/hexablock-app/pull/29) (40 files, +2944, 3 commits, approved by MDiSc, merged 14:21 UTC; commits `dcadf81`, `92c5e47`, `2184f29`). Both rebase merges.

#### Entry 030 — Tests for all the packages, and the `Optional` equality bug they found (client)

- **Date:** 2026-12-10
- **Task / problem:** The shared types, the generic engine, the use cases, the adapters and the four variants had no tests in the app repository. Add them through the public barrels, with a fake cell type and no real variant for the generic code, and make sure that a test that finds a bug reports it instead of hiding it.
- **Tool and model:** Claude Code. Orchestrator: Claude Opus 5.5 (`claude-opus-5-5`). Developer sub-agents (one per test unit, and one for the fix) and quality-control sub-agents: Claude Sonnet 5.5 (`claude-sonnet-5-5`), effort high.
- **Prompt (literal or faithful paraphrase):** AI-written brief (paraphrased from the session log, not the owner's prompt): for each package, AAA tests named `should_X_when_Y` with fake cells (`Pebble`, `Drop`) and fixed seeds; if a test finds a real bug, report it as a skipped `BUG:` test and do not fix it silently; the worked examples of `SCORING.md` must be tests; a contract suite that derives the variants. After the bug appeared, the orchestrator decided to fix it in a separate small PR and to re-enable the test after that merge.
- **Result obtained:**
  - `hexa_common` and `hexa_engine` ([#30](https://github.com/hexablock-grupo2/hexablock-app/pull/30)): 20 and 312 tests (100 % and 98.1 % line coverage). Fake game `PebbleRules`, `PebbleFactory`, `PebbleScoring`; geometry, board traversal, turn flow, pause and the clock, undo and redo with and without limits, "continue game" (`should_draw_same_next_pieces_when_restored_from_seed_to_continue`). The golden values of the project's own xorshift32 generator were checked against an independent Python reference, so they were not produced by the code they test. Two architecture tests: the engine may import only `hexa_common`, `meta`, `dart:core` and `dart:math`, and a scan of the engine sources (comments excluded) finds no variant id, class name or game id comparison. Audit PASS with 8 minors, six fixed.
  - `hexa_application` and `hexa_adapters` ([#31](https://github.com/hexablock-grupo2/hexablock-app/pull/31)): 102 and 221 tests plus 1 skipped. One generic use case served by two fake variants with different cell, move, state and piece types (the single-engine rule at layer 2). Each serializer round-tripped after seeded moves; a continue-game equivalence per variant (play K moves, save, restore from a new repository on the same store, resume, play the same M moves on both, compare state, score, moves, undos, outcome and the seed). The logging and error-handling decorators and the architecture tests of both packages. Audit PASS with 9 minors.
  - The bug ([#32](https://github.com/hexablock-grupo2/hexablock-app/pull/32)): `Optional` equality was asymmetric, because `Empty` compared with `other is Empty<T>`, so `Empty<String>() == Empty<Never>()` was false while the reverse was true; settings loaded without a language did not equal `UserSettings.defaults()`. Gameplay was not affected (the code matches with pattern matching), but any equality on loaded settings or DTOs could be wrong. It was kept as the skipped test `should_equal_the_saved_settings_when_no_language_was_chosen` with a `BUG:` note, as the rule required. Fix: `Empty` equals any `Empty`, `Present` compares only the value, and `readOptionalField` and `readEach` return typed empties. A side effect found by the audit and accepted: `Present(1) == Present(1.0)` is now true, consistent with Dart's number hash. Regression tests include a `runtimeType` test, the only one that fails without the `readOptionalField` fix. Audit PASS with 5 minors; the skipped test was re-enabled after the fix reached `main`, inside [#39](https://github.com/hexablock-grupo2/hexablock-app/pull/39).
  - The four variants ([#33](https://github.com/hexablock-grupo2/hexablock-app/pull/33)): 263 tests, 94.5 % line coverage. Every rejection and scoring path of each variant; no win at 2048 in Merge; the Sort cascade and its tie break; Fit rotate, place and remove; the three players of `SCORING.md` (Ana 2280 points and 3 stars, Luis 2040 and 3, Bea 1700 and 2) as tests. A contract suite runs the same group on the four factories, so a fifth variant is one more call and an architecture test fails if a variant folder has no contract run. No bug found. Mistake caught: one commit had a 320-character body line, which fails commitlint; the orchestrator found it before pushing and recommitted with wrapped lines after a soft reset, with no force-push. Audit PASS with 2 majors (plan identifiers in code comments, a stale README), both fixed.
  - Two game-design questions came out of the tests. The owner's answers, recorded in the session log, were option A in both: Hexa Merge undo does not rewind the random generator, and the Hexa Lines cap of 4 applies to the streak bonus (the multiplier can reach 5), with only the wording changed.
- **Modifications made by the team:** Reviewed and approved PRs #30–#33, confirmed the independent Python verification of `xorshift32` golden values, accepted the symmetric `Optional` equality contract, and confirmed both game-rule rulings (Hexa Merge undo does not rewind RNG; Hexa Lines streak bonus cap is 4).
- **Lessons learned / limitations found:** Writing thorough unit tests caught a real asymmetric equality bug in previously reviewed `hexa_common` code (`Empty<T>`), and a shared `runContract` suite ensured every concrete variant honors the same Liskov Substitution invariants automatically.
- **Related commits / PR:** [#30](https://github.com/hexablock-grupo2/hexablock-app/pull/30) (33 files, +6565/-1, 7 commits; merged 14:26 UTC; commits `388e61c` to `29daa62`), [#32](https://github.com/hexablock-grupo2/hexablock-app/pull/32) (4 files, +176/-4, 4 commits; merged 14:37 UTC; `953ea01` to `9f4dc3b`), [#31](https://github.com/hexablock-grupo2/hexablock-app/pull/31) (40 files, +6190, 5 commits; merged 14:42 UTC; `02a2ed6` to `3351ac7`) and [#33](https://github.com/hexablock-grupo2/hexablock-app/pull/33) (29 files, +5501/-1, 9 commits; merged 14:47 UTC; `a4c09bc` to `acd4bf9`). All approved by MDiSc at 13:43 UTC and rebase-merged by `manu-neg`.

#### Entry 031 — Variant modules, view models and level loading, with the Hexa Fit move limits and the Hexa Sort placing sound (client)

- **Date:** 2026-12-10
- **Task / problem:** Put the logic behind the screens in pure Dart: the part of each variant that a screen needs (cell, gesture and panel mappers, serializer, sounds) gathered in one module per game; one generic game view model for the four variants and the view models of the other six screens; and the 25 level files turned into playable games, with bad data as a failure and never an exception.
- **Tool and model:** Claude Code. Orchestrator: Claude Opus 5.5 (`claude-opus-5-5`). Developer sub-agents (modules, view models, level loading, Sort sound) and the quality-control sub-agents of each unit: Claude Sonnet 5.5 (`claude-sonnet-5-5`), effort high. The author of the Fit move limits is not recorded in the log (the commit is on the wave 2 branch).
- **Prompt (literal or faithful paraphrase):**
  - Owner, literal: "keep going and keep the progress page updated". Requirement relayed by another session and recorded in the log as the owner's, not a message of this session: a Hexa Fit piece must turn in both directions, and sound has to work.
  - AI-written brief (paraphrased from the session log and the plan, not the owner's prompt): a module per variant on the frozen contracts, with swipe, tray and panel mappers and nothing that switches on a game id; `GameViewModel` with a busy guard and ignored gestures; the account forms follow the API; read levels through ports and build the factory of one level without asking which game it serves; the key test must build and start every one of the 25 real level files.
- **Result obtained:**
  - Modules: `HexaLinesModule`, `HexaMergeModule`, `HexaSortModule`, `HexaFitModule`. A Merge swipe angle is rounded to the nearest 60 degrees (so `-60` and `420` work, NaN is ignored); the Fit tray lists only the unplaced pieces, in the same order for the panel and the gesture mapper, so a placed piece never shifts the indexes; rotation works in both directions. A test compares each descriptor with the capabilities of its factory, checks that every sound id has a bundled file and that the four modules together equal `AudioEventListener.defaultSounds`. The Sort serializer and its cell mapper share one `stackChips` function. The orchestrator accepted that the modules first took their leaderboard rule and factory provider by constructor, and a later unit made each default its own, so registering a variant takes no argument.
  - View models: `GameViewModel` (one action at a time, the others answer `busy`; a gesture that is not a move answers `gesture-ignored` without calling a use case; a tap with a tray item selected becomes a drop; a pause that arrives during a move is remembered and applied when it ends), `PlayableVariant`, `VariantCatalog` (duplicate game ids throw), and the home, level selection, result, settings, login and leaderboard view models. The account forms follow the API (email shape, username 3 to 20 characters, password 8 to 72 bytes counted in UTF-8). The leaderboard and level selection ignore an answer that arrives after a newer request started. The two mute switches move at once and their commands wait in a queue so the last tap wins. The one layer 2 change is `levelId` in `ActiveGameResponse`, so a continued level game shows its level. Two limits reported by the developer (a continued level game showed no level; a pause during a move was dropped) were fixed in the unit by the orchestrator's decision, instead of being documented.
  - Level loading: `AssetLevelSource` reads one JSON file per level (a file that is not JSON, not a level, of another game or with a repeated id fails the whole list); `CompositeLevelSource` (Composite) joins sources, the later one wins, and an unreachable server never hides the bundled levels; `LevelRepository` lists by order then id; `FitLevelReader` and `SortLevelReader` (Strategy) leave the checks to the level builders of layer 1; `LevelGameFactoryProvider` is one generic class for every game with levels and `EndlessGameFactoryProvider` serves Lines and Merge. `should_build_every_shipped_level_when_level_files_are_read` reads the 25 real files, builds the factory of each and starts a game with a fixed seed. The audit's findings were fixed: a Sort level from the server could ask for a huge board (a radius cap of 10 was added), and duplicate ids and an order below 1 are rejected.
  - Hexa Fit move limits: a turn counts as a move in the code, but the limit of each level, which decides the "few moves" star, had been set (earlier, with AI help in the API repository) without counting turns, so the star was out of reach on some levels (the fewest possible moves of level 15 is 17 and its limit was 15). It was found by the API session cross-reading both repositories, not by a test. The new rule is: the limit is the pieces, plus the fewest turns, plus a margin; all 15 limits went up (level 15 from 15 to 23). The owner chose to raise all of them, recorded in the log as relayed by the merge session and confirmed by the owner. The 25 level files were verified byte-identical to the API `main`.
  - Hexa Sort placing sound: placing a stack raised no event, so a placement without a merge was silent. The orchestrator decided to treat it as a defect, because sound has to work: a new `StackPlaced` event raised first in the turn (it scores nothing) in `hexa_variants`, mapped to the existing `place` sound by the Sort module and the default table. It is a change to the domain layer after it was reviewed; nothing was added to the generic engine.
  - Tests at the end of the unit: modules 357 in `hexa_adapters` at 93.2 %; view models 416 at 91.4 %; level loading 358 at 94.7 %. Audits: modules PASS with 8 minors (a leftover default rule went to the gateway unit); view models PASS with 1 major and 7 minors (the major is not described in the log), fixed in four commits; level loading PASS with 2 majors and 6 minors.
- **Modifications made by the team:** Reviewed the variant modules, `GameViewModel` busy/pause guards, and `CompositeLevelSource` in PR #39, and approved raising all 15 Hexa Fit move limits so the 3-star move threshold accounts for piece rotations and remains reachable on every level.
- **Lessons learned / limitations found:** Cross-checking code rules against data files caught impossible star limits in Hexa Fit that unit tests alone missed, and security-minded QC audits caught unbounded remote board radii and fallback ordering bugs in `CompositeLevelSource`.
- **Related commits / PR:** All inside [#39](https://github.com/hexablock-grupo2/hexablock-app/pull/39) (see the entry on the assembly): `feat(data): add the variant modules, view models, levels and online play`, 70 commits, merged 2026-12-10 16:32 UTC as a rebase merge, last commit `e1f4eef` on `main`. It replaced the closed [#37](https://github.com/hexablock-grupo2/hexablock-app/pull/37) (`feat(levels): load the bundled levels and build their games`) and [#38](https://github.com/hexablock-grupo2/hexablock-app/pull/38) (`feat(ui): add one module for each game variant`); the view models and the Sort sound had no PR of their own.

#### Entry 032 — HTTP client, online gateways, accounts on one device, aspects and reset progress (client)

- **Date:** 2026-12-10
- **Task / problem:** Let the app talk to the API in layer 3 without any other code knowing about URLs, timeouts or tokens; connect the account, progress and leaderboard endpoints; decide for each game what a leaderboard result contains; never send the same result twice; run with no API address; and wrap every use case in the cross-cutting aspects in one place. The audit then found that two accounts on one phone would mix, which changed the design.
- **Tool and model:** Claude Code. Orchestrator: Claude Opus 5.5 (`claude-opus-5-5`). Developer sub-agents (HTTP client, gateways, aspects and reset) and their quality-control sub-agents: Claude Sonnet 5.5 (`claude-sonnet-5-5`), effort high. The account-scoping fix: Claude Opus 5.5, effort high. The sync race and the account documents, and a QC of the previously unaudited parts: Claude Sonnet 5.5, effort high.
- **Prompt (literal or faithful paraphrase):** AI-written brief (paraphrased from the session log and the plan, not the owner's prompt): follow `API_CONTRACT.md` of the API; test with `MockClient`, no real network and no real waiting; Fit results carry stars and never a score; the app must run offline; `UseCaseAspects` and a `ResetProgress` command so the player can recover from unreadable saves. The orchestrator's decision after the audit: scope progress and the sent-results ledger by account, delete nothing on login or logout, and give the guest progress to the first account that logs in.
- **Result obtained:**
  - `HexaApiClient`: requests built from an injected base URL (only `http` and `https`, redirects not followed), path segments encoded by the client (an id with `/`, `#`, `?`, `%` or accents stays one segment; `.`, `..` and empty segments are refused locally), the server's error code kept, `network-unavailable` for any exception so `send()` never throws. On a 401 it asks once for new tokens and sends the request again; concurrent 401s share one refresh; a refresh answered with 401 clears the tokens. Tokens never reach a log or an error. `http` is the only dependency added, in `hexa_adapters`, because a pure Dart library is used directly by layer 3. The audit of the client FAILED with a blocker (a refresh finishing after a logout restored the session); fixed so that a logout or login during a refresh answers `unauthenticated` and leaves the tokens alone, and the path became a list of segments. The re-audit passed.
  - Gateways: `HttpAuthGateway`, `HttpProgressGateway`, `HttpLeaderboardGateway`. A progress push carries only values inside the API's limits, because one bad entry makes the server save nothing; if the server still refuses, the games and then the levels are sent one by one so only what is refused is left out. Three submission strategies (Strategy, `ILeaderboardSubmission`): stars for Fit (never a score), score for Sort, outcome and score for Lines and Merge; an unfinished game is never sent. `SentResultsLedger`: a result is sent only when it beats the last one sent and is recorded only after the server accepted it; one the server refuses for its content is skipped so it does not block the others; results are sent one at a time. `CachedRemoteLevelSource` keeps the server's levels with their `ETag`, waits 3 seconds at most and keeps the saved levels on any failure. `OfflineServer` answers `offline` to every call, for a build with no API address.
  - The audit of the gateways FAILED with 1 blocker, 2 majors and 7 minors. The blocker: local progress and the ledger belonged to the device, not to an account, so a second account on the same phone would inherit the first one's progress and "already sent" marks. Fix (Opus): progress and ledger are keyed by account (`account.<id>.progress.<game>`, `account.<id>.submitted.<game>`); `ProgressOwners` remembers which account owns the progress and only a login changes it; the guest has the keys without prefix and the first account that logs in inherits them; after a logout the last account stays the owner; a sync keeps the account it started with and a request is never sent with another account's tokens; a damaged owner record is repaired by the next login. New classes: `ProgressOwner`, `ProgressOwners`, `OwnedKeyValueStore`, `OwnerAuthTokenRepository`, `PerOwnerCommand`. The re-audit found one new major (a damaged owner record blocked login), fixed. Known limit: a game left half played belongs to the phone, not to the account.
  - Sync order fix: `SyncProgressUseCase` read the device progress and then waited for the server, so a result earned during the wait was overwritten when the merge was saved. It now asks the server first and only then reads, merges and saves, with nothing slow in between; two tests record a result while the pull is waiting.
  - Aspects and reset: `UseCaseAspects` wraps a use case as Logging, then ErrorHandling, then the use case, so the log shows the final result after any retry; retries are opt-in. `ResetProgress(gameId)` and `IProgressRepository.delete` (deletes without reading, so it also removes unreadable progress); the settings view model runs it with a busy guard. The orchestrator decided, and flagged for the team, that the reset clears this device only: for a logged-in player the next sync brings the account's copy back, because the API has no delete.
  - Tests at the end of the wave: `hexa_adapters` 872 and `hexa_application` 115, with the gateways at 97.1 % on their branch.
  - Known risks written in the PR: a level that the server does not know makes it refuse the whole `PUT /progress` (the client then sends in parts, one request per level); the leaderboard cache that `API_CONTRACT.md` mentions is not done because the app has none.
- **Modifications made by the team:** Reviewed the 401 refresh deduplication against `API_CONTRACT.md`, verified the three `ILeaderboardSubmission` strategies and `SentResultsLedger`, and accepted per-account key prefixing (`OwnedKeyValueStore`), guest-progress inheritance on first login, and device-only reset semantics.
- **Lessons learned / limitations found:** Independent QC audits caught two high-severity real-world flaws—shared device storage mixing two accounts and a pull-then-overwrite sync race—demonstrating why automated multi-account and concurrency tests are critical for offline-first clients.
- **Related commits / PR:** Inside [#39](https://github.com/hexablock-grupo2/hexablock-app/pull/39) (merged 2026-12-10 16:32 UTC, last commit `e1f4eef` on `main`); no PR of its own.

#### Entry 033 — ADRs, design documents and scoring documentation (client)

- **Date:** 2026-12-10
- **Task / problem:** `main` had only the ADR template. The five ADRs of the archived `feat/frontend` branch described an older design (layer 3 inside `lib/`, repositories using `shared_preferences`, the variants inside the engine). Rewrite them to match the code that ships, make `docs/DESIGN_DECISIONS.md` and `docs/KNOWN_ISSUES.md` agree with the code and the ADRs, and fill in `docs/SCORING.md`, which still had `TODO` for three variants.
- **Tool and model:** Claude Code. Orchestrator: Claude Opus 5.5 (`claude-opus-5-5`). Developer sub-agents (ADRs and design documents, scoring, the settings test and wording) and their quality-control sub-agents: Claude Sonnet 5.5 (`claude-sonnet-5-5`), effort high.
- **Prompt (literal or faithful paraphrase):** AI-written brief (paraphrased from the session log, not the owner's prompt): amend ADR-0001 to 0005 to the package layout, do not port the one-hop change of `feat/frontend` (layer 3 uses interfaces for the device and layer 4 holds the plugins), then refresh the two documents so nothing contradicts the ADRs; and fill the TODOs of `SCORING.md` with worked examples redone by hand against the code.
- **Result obtained:**
  - Five ADRs, all Proposed: 0001 Flutter app plus five pure Dart packages; 0002 the layer-to-package mapping (layer 3 is `packages/hexa_adapters`; only what needs Flutter or the device sits behind a layer 3 interface; `package:http` used directly; the earlier "one hop" idea recorded as superseded, with its reasons); 0003 the class diagram as baseline with its deviations; 0004 `IObservable` in layer 3 and the notifier in layer 4; 0005 pointy-top hexagons kept out of the domain. `DESIGN_DECISIONS.md` rows changed to match the code; `KNOWN_ISSUES.md` closed the resolved items and added a "Known limits" section.
  - Mistake caught: the first audit failed the unit because some lines called this wave's own code "planned"; they were reworded. A later commit corrected what the ADRs say about the game view model.
  - `SCORING.md` documents the points of each action, the combo and streak, how a game ends, the stars and the leaderboard value, with worked examples: Lines 3 + 17 x 10 x (2 + 1) = 513; Fit with the three players; Sort 3 + 4 chips + 50 = 57; Merge 4 + 16 = 20. The leaderboard section states the decided rule (Fit boards rank by stars and Fit points stay local), which was ahead of the code until the gateways landed. Audit PASS with 2 majors (the "target versus `main`" wording and the PR text), fixed. The two owner answers recorded in the log (Hexa Merge undo does not rewind the generator; the Lines cap applies to the streak bonus) changed only wording and a known-limits line. Pushing that wording dismissed a teammate's earlier approval of the scoring PR.
  - The settings test `should_equal_the_saved_settings_when_no_language_was_chosen` lost its `skip` and its `BUG:` note once the `Optional` fix was on `main`; it passes.
  - What the team still had to confirm, batched by the orchestrator: ADR-0001 to 0005 (all Proposed), the two rows whose "Decided" content changed (no auth or cache decorator in the app; the app has its own tests) and the two-hop storage.
- **Modifications made by the team:** Reviewed ADR-0001 to ADR-0005 against the implemented packages, verified the worked scoring arithmetic in `docs/SCORING.md` against the unit tests, and later accepted all five ADRs with team decider names once full app testing completed.
- **Lessons learned / limitations found:** Documentation written ahead of code quickly drifts into stale "planned" claims; auditing docs strictly against merged code kept `SCORING.md`, ADRs, and `KNOWN_ISSUES.md` truthful.
- **Related commits / PR:** Inside [#39](https://github.com/hexablock-grupo2/hexablock-app/pull/39) (merged 2026-12-10 16:32 UTC, last commit `e1f4eef` on `main`). It replaced the closed [#34](https://github.com/hexablock-grupo2/hexablock-app/pull/34) (`docs(repo): document the scoring of the four variants`) and [#36](https://github.com/hexablock-grupo2/hexablock-app/pull/36) (`test(data): re-enable settings equality test after optional fix`).

#### Entry 034 — Orchestrating the two waves and merging their pull requests (client)

- **Date:** 2026-12-10
- **Task / problem:** Deliver the app plan (the client implementation instructions) in one working session, with the owner away for most of it, and get it into `main` without breaking CI. This entry explains the method and the merges, which the other entries only summarise.
- **Tool and model:** Claude Code. Orchestrator: Claude Opus 5.5 (`claude-opus-5-5`) in the main session. Work units: `developer` and `quality-control` sub-agents (Claude Sonnet 5.5, `claude-sonnet-5-5`, effort high, except the contracts unit, the account fix and the composition root, which ran on Opus 5.5 effort high); small mechanical agents on Claude Haiku (exact model id and effort not recorded) kept the progress page up to date. The merges were done by a separate Claude Code session through the owner's GitHub account (`manu-neg`).
- **Prompt (literal or faithful paraphrase):** Owner, literal: "Can you read the hexablock app implementation instructions and proceed? Keep in mind that it hasnt been merged to main yet but feel free to ask the other session about it. Use /orchestrate if needed and at the end /ai-usage-entry"; "Ill have to leave for a while so do either take simple decisions and if they are very important have them in a batch for me when i return. Finally, do all non-blocking work that you can and put the summary in the html file. Delegate this too"; "keep going and keep the progress page updated"; and, later, "Before merging the final PR also add the /ai-usage-entry with detailed explanations to all the pr merges and implementation". Rules that reached this session through the merge session as the owner's, not as messages of this session: the merge session only merges, and use as few pull requests as possible, one per wave.
- **Result obtained:**
  - Method: each plan unit ran as one `developer` sub-agent plus one independent read-only `quality-control` sub-agent, every unit in its own git worktree from `origin/main`. Developers committed locally; the orchestrator ran the checks, pushed and opened the PR only after the audit passed, so no branch needed a force-push. `/orchestrate` was not used (the brief already defined the process). The orchestrator checked commit bodies against the 100-column commitlint rule before pushing.
  - First wave: the PRs #25 to #35 (and the documents PR #24), merged in this order, all rebase merges by `manu-neg` after approval by a teammate: #28 at 14:06 UTC, #24 at 14:08, #27 at 14:13, #29 at 14:21, #30 at 14:26, #35 at 14:32, #32 at 14:37, #31 at 14:42, #33 at 14:47, #26 at 14:53 and #23 (tooling) at 14:57. The order was the orchestrator's decision: any order for the independent ones and #26 (the coverage gates) last, because merging it first would turn `dart-packages` red on every other PR. Replaced PRs: #25 by #35 and #8 by #24, in both cases after checking that the diff against the replaced PR was only the conflict.
  - Second wave: the dependent units had waited for the first wave to merge, because stacked PRs were forbidden, and four separate PRs (#34, #36, #37, #38) were opened. When the one-PR-per-wave rule arrived, the units were combined on one branch. The orchestrator checked with `git merge-tree` that the open branches did not conflict, ran combined test runs (adapters 665 tests, then 789 after the gateways, 866 after the account fix; 1,608 tests in total at the end), had the parts that were not yet audited audited, and had a separate agent write the README and the PR text. [#39](https://github.com/hexablock-grupo2/hexablock-app/pull/39) (181 files, +17526/-159, 70 commits) was opened on 2026-12-10, all eight checks green, approved by `marid29` at 16:30 UTC and merged at 16:32 UTC. #34, #36, #37 and #38 were closed with a link to it (a teammate had approved #38, and an approval of #34 had been dismissed by a later push).
  - Statistics from the agent ledger for the first wave: 7 implementation runs by Sonnet (effort high), with 11 fix cycles and one model failure (the 320-character commit body); 9 Sonnet and 1 Opus quality-control audits, all PASS or fixed before the push; one Opus engine-design run. Incidents: the Maven 429 on the APK step; a commit body over 100 columns, in two units; the plan's dependency-table gap; a report of an agent that said `INTERNET` was missing from the release manifest, wrong, found by the orchestrator checking the file.
  - Cross-repository check: the project handoff said Hexa Fit is ranked by stars while the API documents still said summed scores; the API session answered that its code already ranked Fit by stars and rejected a score for Fit with 422 (only its docs were stale), which became a requirement for the online gateways.
- **Modifications made by the team:** Reviewed and approved the first-wave PRs (#24–#35) and wave-2 assembly PR #39 (`marid29` approval, `manu-neg` rebase merge) with green CI across all 8 workflows; directed merging coverage gates (#26) last and keeping PR count consolidated per wave.
- **Lessons learned / limitations found:** Pairing every implementation sub-agent with an independent read-only QC auditor in isolated worktrees caught real blockers (refresh/logout race, account key mixing, commitlint line length) before reaching `main`, while requiring human sign-off on cross-repo contract mismatches.
- **Related commits / PR:** #25 to #39 as described; the merged PRs are on `main` as rebase merges (`main` after the second wave: `e1f4eef`). Detailed per-PR facts are in the entries above.

#### Entry 035 — Platform drivers: storage, sound, assets, configuration and Android backups (client)

- **Date:** 2026-12-10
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
- **Modifications made by the team:** Reviewed the Layer 4 platform drivers in PR #40, confirming HTTPS-only release API configuration, Android backup exclusions for encrypted token storage, and clean separation of plugins from `packages/hexa_adapters`.
- **Lessons learned / limitations found:** Fake platform-channel tests verify adapter contracts and lifecycle state machines reliably, but real-device checks remain necessary for physical audio focus, speaker balance, and OS-level storage behavior.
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

#### Entry 036 — Generic game screens, rendering and navigation, with two audit rounds (client)

- **Date:** 2026-12-10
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
- **Modifications made by the team:** Played all four variants on the Android emulator and web preview, confirmed bidirectional Hexa Fit rotation controls, localized move-refusal feedback, and landscape/small-screen layout fixes, and later added Welcome screen auth/settings shortcuts and theme chip polish in Entry 052.
- **Lessons learned / limitations found:** Two structured audit passes caught subtle UX bugs (rapid double-tap duplicate routes, sideways drag direction in landscape, stale pause flag) that initial happy-path widget tests missed.
- **Related commits / PR:** [#40](https://github.com/hexablock-grupo2/hexablock-app/pull/40) (subjects only, because a rebase merge changes the hashes):
  - Rendering, texts and screens: `feat(ui): add the generic board painter, hex layout and observed builder`; `feat(i18n): add the screen texts in spanish and english with key lookups`; `feat(ui): add the home screen with one card per game of the catalog`; `feat(ui): add the level selection screen with locked levels and stars`; `feat(ui): add the pause menu screen`; `feat(ui): add the generic game screen with board, tray and hud`; `feat(ui): add the result screen with next level and retry`; `feat(ui): add the settings screen with language, mute and reset progress`; `feat(auth): add the login and register screen with translated errors`; `feat(leaderboard): add the leaderboard screen with points and stars`; `feat(ui): add the navigation between screens and the app root`; `test(ui): guard the app against variant imports and game id checks`.
  - First audit round: `fix(ui): disable undo and redo while the game is paused or finished`; `fix(ui): keep the tray selection when the selected piece is turned`; `fix(i18n): say why the game refused a move, in spanish and english`; `fix(ui): reload the level list when it is shown again`; `fix(ui): keep the game usable on small and landscape screens`; `feat(ui): draw a mark per colour and keep tall piles inside the board`; `fix(ui): give the empty cell border a 3:1 contrast`; `feat(ui): preview the cells of a dragged piece and describe the board`; `fix(ui): pause the game once when the app hides and then pauses`; `fix(ui): handle failures of the game screen and the saved game error`; `fix(ui): open one screen on a double tap and ignore dialogs`; `fix(i18n): use plurals for stars in spanish and english`; `test(ui): check the tray title and the draggable count apart`; `chore(ui): remove an unused import from the board view`.
  - Second audit round: `fix(ui): act on a screen only while it is the one on top`; `fix(ui): drag tray pieces sideways when the tray is beside the board`; `fix(ui): pause a game that was hidden while it loaded, compare codes`; `feat(ui): let a board say that its cells can stack`; `fix(ui): keep the board size and tap what is drawn on a pile board`; `fix(ui): do not carry a pause over to the next game`; `fix(ui): keep the old level list when a reload fails`; `fix(ui): dispose a game view model when no screen uses it`; `test(hexa-sort): build the board mapper as a constant in its test`; `test(ui): keep the fake game usable after the navigator disposes it`.

#### Entry 037 — Settling open design decisions, with ADR-0001 to 0005 kept as Proposed (client)

- **Date:** 2026-12-10
- **Task / problem:** The five ADRs and several rows of `docs/DESIGN_DECISIONS.md` were still marked Proposed, although the code that they describe already existed. The owner asked the AI to recommend decisions for the open points and to take the clear ones itself (literal prompt below).
- **Tool and model:** Claude Code, Claude Opus 5.5 (`claude-opus-5-5`), the orchestrator. No sub-agent is recorded for this change; the log does not say whether the orchestrator or an agent made the edit.
- **Prompt (literal or faithful paraphrase):** Owner, literal: "Can you recommend decisions for all those things and if theyre a clear answer take them yourself please. Update the html once done". This is the owner's own prompt; the "things" are the batch of open decisions that the orchestrator had been collecting for the owner during the session (the batch itself was written by the AI).
- **Result obtained:**
  - The orchestrator recommended and took, as recorded in the session log: ADR-0001 to 0005 accepted; the Hexa Fit and Hexa Lines rows (R5 and R6) and the libraries row (F5) of `docs/DESIGN_DECISIONS.md` moved from Proposed to Decided; the choice of storage through two hops (interfaces in layer 3, plugins in layer 4) kept, with the professor's opinion still open; the decisions that the app has no auth or cache decorator and has its own tests, and that "reset progress" clears only the device, kept as they were; no shared key between the app and the API; a date after which the first release goes out offline if no API address exists.
  - In the PR, the change is one documentation commit: the status lines of the five ADRs and of the rows S1, F2, F4, F5, R5 and R6 of `docs/DESIGN_DECISIONS.md` (6 files, 11 lines changed). It changes no code and no wording of any decision.
  - The ADRs went back to Proposed in the same PR. The team had already rejected the same change on 28 November, because it had not reviewed them, and the AI did not check that before accepting them again. Asked whether the whole team had read them, the owner answered no. R5, R6 and F5 stay Decided.
  - What it does not close: the professor's view on the two-hop storage is still an open question.
- **Modifications made by the team:** Reverted the AI's premature `Accepted` status on ADR-0001 to ADR-0005 during PR #40 review until the team finished reviewing them together, confirmed `R5`, `R6`, and `F5`, and formally accepted all five ADRs with team deciders (`MDiSc, manu-neg, marid29`) before final delivery.
- **Lessons learned / limitations found:** Architecture ownership stays with the team—even when delegating routine recommendations to AI, formal ADR acceptance must only happen after team review so every member can defend each decision orally.
- **Related commits / PR:** [#40](https://github.com/hexablock-grupo2/hexablock-app/pull/40): `docs(adr): accept ADR-0001 to 0005 and settle R5, R6 and F5`, then `docs(adr): set ADR-0001 to 0005 back to proposed`.

#### Entry 038 — Composition root: wiring the real app, its real-wiring tests and fixes found for the phone (client)

- **Date:** 2026-12-10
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
- **Modifications made by the team:** Reviewed `lib/frameworks/di/` (`AppComposition`, `variants.dart`, `variant_wiring.dart`) in PR #40, verified that registering a variant stays confined to the composition root and is guarded by `app_dependency_rule_test.dart`, and confirmed the real-wiring integration suite.
- **Lessons learned / limitations found:** Running the real composition root end-to-end against fake plugins caught real wiring defects (15/15 injected mutations detected), while device/OS constraints (Android 15 edge-to-edge bars, audio frame polling) still required targeted runtime fixes.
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

#### Entry 039 — Log out, and the login race fixes (client, final PR)

- **Date:** 2026-12-10
- **Task / problem:** There was no way to log out. A logged-in player saw the login form again, and pressing Back at the exact moment a login answered could close the home screen. Add a log out that works without a network and keeps the progress with the last account, and fix what the audit found.
- **Tool and model:** Claude Code. Orchestrator: Claude Opus 5.5 (`claude-opus-5-5`). Developer sub-agent: Claude Sonnet 5.5 (`claude-sonnet-5-5`), effort high. Quality-control sub-agent: Claude Sonnet 5.5, effort not recorded.
- **Prompt (literal or faithful paraphrase):** AI-written brief (the orchestrator's instruction to the developer sub-agent, paraphrased from the session log, not the owner's prompt): add a `Logout` command and a `GetAuthStatus` query over the token repository, wire them with the aspects, let the account screen ask the device first, guard `onSignedIn` with `isCurrent` like the other screens, with tests; keep the change small. The orchestrator (the AI) decided to do it right after PR #40 so as not to delay the first APK.
- **Result obtained:**
  - `Logout` and `GetAuthStatus` with their use cases in `hexa_application`; logging out only deletes this device's tokens, so it works offline, and `ProgressOwners` is untouched, so the progress stays with the last account. The account screen shows "signed in" with a Log out button, or the login form; the tokens hold only an account id, so the screen does not say which account. Texts in English and Spanish. `AppNavigator.onSignedIn` checks `isCurrent`, which fixes the black screen after a late login answer.
  - Audit FAILED with 0 blockers, 2 majors and 3 minors: a token refresh could restore the tokens after a logout (old code from the gateway unit, which only matters now that log out exists), and `LoginViewModel.open` could apply an older answer or wait for ever when the status query threw. Fixes: `IAuthTokenSource` gained `replaceIf` and `clearIf`, and `SecureAuthTokenRepository` runs store, clear, replaceIf and clearIf one after another so the check and the write cannot be split; `open` applies only the latest answer and always ends checked; a failing status query means signed out. A view model test that could not fail was replaced with gated-answer tests. The re-audit passed.
  - Tests of the final branch: 605 app, 120 application and 910 adapters (agent-run). Known limit, written in the docs: the server is not told about the log out.
- **Modifications made by the team:** Reviewed the serialized token queue (`replaceIf`/`clearIf`) in `SecureAuthTokenRepository` and `LoginViewModel.open` staleness guard in PR #41, confirming why check-and-write atomicity prevents a late refresh from reviving a logged-out session.
- **Lessons learned / limitations found:** Adding a new feature (`Logout`) exposed a latent concurrency race in earlier token-refresh code—proving that new state transitions require re-auditing adjacent async flows.
- **Related commits / PR:** [#41](https://github.com/hexablock-grupo2/hexablock-app/pull/41), commits by subject: `feat(account): let a player log out and keep Back from closing home`; `fix(account): keep a logout from being undone by a late answer`; `fix(account): treat a failing status query as signed out`.

#### Entry 040 — README, extensibility guide and class diagrams generated from the code (client, final PR)

- **Date:** 2026-12-10
- **Task / problem:** Deliver the documents the statement asks for and make them true: a project README, an extensibility guide that shows how a fifth game is added, and the layers, extensibility and class diagrams, all checked against the code.
- **Tool and model:** Claude Code. Orchestrator: Claude Opus 5.5 (`claude-opus-5-5`). Developer sub-agents (the README and the guide; the diagrams; the logout and docs follow-ups) and the documents' quality-control sub-agent: Claude Sonnet 5.5 (`claude-sonnet-5-5`), effort high. The agent that ran the Hexa Fill trial is not named in the log.
- **Prompt (literal or faithful paraphrase):** Owner, literal request for the final delivery: "Before merging the final PR also add the /ai-usage-entry with detailed explanations to all the pr merges and implementation". AI-written brief (paraphrased from the session log, not the owner's prompt): write the README and `docs/EXTENSIBILITY.md` from what exists and what is claimed, try the guide's steps on a throwaway branch with a minimal fifth game, redraw the architecture diagrams from the code and add a model check, then align the stale texts.
- **Result obtained:**
  - `README.md`: what the project is, the four layers and where each lives, how the SOLID principles and the patterns appear with links to the real files, the tests (with the real counts: `hexa_common` 26, `hexa_engine` 313, `hexa_variants` 267, `hexa_application` 120, `hexa_adapters` 910 and the app 605, 2,241 in total), how to run and build. It says offline behaviour and no web claims truthfully.
  - `docs/EXTENSIBILITY.md`: the steps of a fifth game, "Hexa Fill", in layers 1, 3 and 4, what is only needed in some cases (levels, a new sound, a new refusal text), tests, and what does not change and why. The steps were tried on a throwaway branch that was never pushed or merged and whose code is not in the repository; the guide records the result of that trial: 32 files changed, 640 insertions, 10 deletions. It also says honestly that the lists of names of the architecture tests guard only the four existing games.
  - Diagrams: the single class diagram was replaced by the layers diagram, the extensibility diagram and 16 class sheets, generated from a model (`class-model.mjs`) by the build scripts of `docs/diagrams/tools`. `check-model.mjs` with `dart-scan.mjs` compares the model with the Dart code and reports no difference (also after the logout classes were drawn). The viewer is rebuilt.
  - Documents aligned with the code: ADR text, `DESIGN_DECISIONS.md`, `KNOWN_ISSUES.md`, the root README and `CONTRIBUTING.md` (an MIT licence and the rebase-only merge rule; what the rules of `main` really enforce, read from the GitHub API: only commitlint is a required check). ADR-0001 to 0005 and the rows S1, F2 and F4 stay Proposed, as the team decided.
  - Audit of the documents: FAIL with 2 blockers, 9 majors and 11 minors, although the code match was reported as very good (stale texts that said layer 4 or the diagrams were missing, claims that were not true). All were sent back and fixed. Left for the team: the names in the ADRs' "Deciders" lines, the statuses of S4, S5, R2 and R4 in `DESIGN_DECISIONS.md`.
  - Not verified: not every diagram sheet was looked at by eye, and several are very wide for printing.
- **Modifications made by the team:** Verified the README, `docs/EXTENSIBILITY.md`, and `check-model.mjs` claims in PR #41, kept ADRs `Proposed` until team review, and later distilled the 16-sheet class diagram into a focused, clickable Core Architecture Class Diagram in Entry 052.
- **Lessons learned / limitations found:** Testing `EXTENSIBILITY.md` by implementing a real throwaway fifth variant (`Hexa Fill`) proved the OCP steps worked end-to-end, while the doc audit exposed how easily AI leaves stale "missing/planned" claims behind.
- **Related commits / PR:** [#41](https://github.com/hexablock-grupo2/hexablock-app/pull/41), commits by subject, grouped: `docs(readme): write the project readme`; `docs(repo): write the extensibility guide`; `docs(docs): redraw the client architecture diagrams from the code`; `docs(docs): check the composition root box and the extensibility drawing`; `docs(adr): update what layer 4 now has and the resolved issues`; `docs(repo): add the MIT license and the rebase-only merge rule`; `docs(repo): fix texts that said layer 4 and the diagrams were missing`; `docs(readme): say how the home screen behaves offline and drop web claims`; `docs(repo): align the docs with what exists and what is claimed`; `docs(repo): add the merge target answer and fix the stale files`; `docs(repo): describe log out and what the main rules enforce`; `docs(readme): write the real test counts`; and the `docs(repo): log the ai usage of the playable app` commit that adds the entries of PR #40.

#### Entry 041 — Look and feel: orchestrating the work on one branch (client)

- **Date:** 2026-12-11
- **Task / problem:** After playing v1.0.0 on a phone, the owner asked for 17 changes so that it feels like a game: animations in the four games, clear good and bad sounds, no alerts over the controls, easier pickup, better music with volumes, hints, the end of a game, and themes. Another Claude Code session wrote the design and a clickable simulator; this one built it.
- **Tool and model:** Claude Code. Orchestrator: Claude Opus 5.5 (`claude-opus-5-5`). Developer sub-agents on Claude Opus 5.5 for the units with design risk and Claude Sonnet 5.5 (`claude-sonnet-5-5`) for the rest; quality-control sub-agents on Opus 5.5 and an architecture reviewer on Sonnet 5.5, all with effort high. At most four at once. The model of the planning session is not recorded here.
- **Prompt (literal or faithful paraphrase):** Owner, literal (shortened): "You are tasked to execute the implementation plan that is currently being generated y the other session. [...] Then you should /orchestrate the implementation. You must ensure everything gets onto the look and feel branch [...] and also that you dont stop halfway waiting for PRs to be approved. [...] the bar is high. When done, log with /ai-usage-entry your work in the same push. [...] ensure that work is quality work and that these changes dont break our class diagrams. [...] The team values diagrams and documentation so at the end keep them up to date too."
- **Result obtained:**
  - The plan was split into 15 units with their dependencies. Each ran in its own git worktree and was joined to `look-and-feel` in one straight line of commits. A quality-control agent read the plan before any code, found 4 contradictions in it and proposed about 25 extra tests.
  - Decisions the owner took on Telegram: the four new themes are in, one floating "+N" per turn, and a test version tagged from this branch.
  - No pull request and nothing on `main`, as the owner asked: the team tests the app first.
- **Modifications made by the team:** Played the `look-and-feel` build (`v1.1.0-rc.2`) on phone/emulator, kept all 17 gameplay improvements, then refined the Welcome screen actions, theme unlock celebration, faceted hex look, and theme chip selection in PR #47 and Entry 052.
- **Lessons learned / limitations found:** Prototyping animations and feel in a clickable simulator before coding aligned expectations quickly, and pre-code plan auditing caught 4 spec contradictions before a single Dart line was written.
- **Related commits / PR:** branch `look-and-feel`, no pull request yet. The entries below list the commits by subject.

#### Entry 042 — A turn reports its events, and a move can be checked without playing it (client)

- **Date:** 2026-12-11
- **Task / problem:** To animate a turn the screen must know what happened in it, and to outline a piece it must know whether it fits, without copying any rule into the screen.
- **Tool and model:** Claude Code. Developer sub-agent: Claude Opus 5.5 (`claude-opus-5-5`), effort high. Orchestrator: Claude Opus 5.5.
- **Prompt (literal or faithful paraphrase):** AI-written brief (paraphrased): return the events of a played move in `ActiveGameResponse`; make the generic slider record where every cell went; add a check of a move to the rules, the engine and the session; expose it through one query and give the screen the set of accepted gestures. No branch on the game.
- **Result obtained:**
  - Layer 1: `CellSlide` and `SlideOutcome.moves` (generic), the events `TilesSlid` and `FitPieceTurned`, `PiecePlaced` with its cells and colour, and `IGameRules.check`, which the rules template answers with the same validation that a real move uses.
  - Layer 2: `ActiveGameResponse.events`, and the query `CheckMoves` with its use case. `AppError.isRefusal` tells a refused move from a failure.
  - Layer 3: `AllowedGestures`, kept in `GameScreenState`, and `GestureCheck`, which asks about every possible placement after each turn.
  - Measured before joining it: the check took up to 69 ms in the largest Hexa Fit level, because the state searched the whole board each time. Keeping the placed pieces in the state brought it under 3 ms (agent-run, on the server).
- **Modifications made by the team:** Reviewed `IGameRules.check` and `CheckMovesUseCase`, confirming that both the UI landing preview and actual move execution call the exact same `GameRulesTemplate.validate` method so they can never disagree.
- **Lessons learned / limitations found:** Querying the engine through a read-only Layer 2 use case (`CheckMoves`) kept all game rules inside Layer 1 with zero duplication, and profiling caught an O(board) bottleneck in Hexa Fit (69 ms → <3 ms).
- **Related commits / PR:** `feat(engine): record where every cell of a slide went`; `feat(hexa-lines): tell which cells a placed piece filled and their color`; `feat(hexa-merge): report where each tile went when a move is played`; `feat(hexa-fit): report when a piece is turned`; `feat(application): answer the events of a played move`; `test(audio): name the events that are silent on purpose`; `feat(engine): check a move without playing it`; `feat(application): tell which moves the active game would accept`; `feat(ui): know which gestures the game would accept`; `perf(hexa-fit): read the placed pieces from the board only once`.

#### Entry 043 — The animation of a turn as data, and the mappers of the four games (client)

- **Date:** 2026-12-11
- **Task / problem:** Pieces jumped to the final board, so nobody could see what a move did. Every game needs its own animation, and a fifth game must not change the shared screen.
- **Tool and model:** Claude Code. Developer sub-agents: Claude Opus 5.5 (`claude-opus-5-5`) for the contract and Claude Sonnet 5.5 (`claude-sonnet-5-5`) for the mappers, both with effort high. Orchestrator: Claude Opus 5.5.
- **Prompt (literal or faithful paraphrase):** AI-written brief (paraphrased): describe the animation of a turn as plain data in layer 3, made by one Strategy per game that its module supplies; a game with none still works; a move is always saved before its animation starts; then write the mappers of the four games with the timings of the simulator.
- **Result obtained:**
  - `TurnAnimation` holds only data: what each cell shows and when, what flies, the effects, the sounds and where the "+N" goes. `ITurnAnimationMapper` is the Strategy, `NoTurnAnimations` the null object, and `IVariantModule.animations()` supplies it.
  - `SortTurnAnimations`, `MergeTurnAnimations`, `LinesTurnAnimations` and `FitTurnAnimations`. The step sounds rise with each link of a chain, and long chains speed up.
  - The sound of a turn moved from the sound tables to the animation, so that it plays when it is seen. A test checks over 200 seeded turns of each game that an event is never voiced twice, and that the last frame of the animation is the real board.
- **Modifications made by the team:** Reviewed the `ITurnAnimationMapper` Strategy and all four variant mappers, kept the simulator-tuned chain timings, and verified via the 200-turn simulation test that no sound plays twice and every animation ends on the exact domain board.
- **Lessons learned / limitations found:** Modeling animations as immutable Layer 3 data (`TurnAnimation`) separated timing logic from Flutter widgets, making animations unit-testable in pure Dart and preserving Open/Closed extensibility for new variants.
- **Related commits / PR:** `feat(ui): describe the animation of a turn as plain data`; `feat(ui): give the game screen the animation of each turn`; `test(ui): check that an animation ends on the real board in any game`; `feat(hexa-sort): animate a turn of hexa sort and hexa merge`; `feat(audio): voice sort and merge through their animations`; `refactor(hexa-sort): share the step sound and the animation length`; `feat(hexa-lines): animate a turn of hexa lines and hexa fit`; `feat(audio): voice lines and fit through their animations`.

#### Entry 044 — Drawing the animations, and the moment when a game ends (client)

- **Date:** 2026-12-11
- **Task / problem:** Play the animation data on the board without ever locking the player out, and show how the game ended before the result screen covers it.
- **Tool and model:** Claude Code. Developer sub-agent: Claude Opus 5.5 (`claude-opus-5-5`), effort high. Orchestrator: Claude Opus 5.5.
- **Prompt (literal or faithful paraphrase):** AI-written brief (paraphrased): move the drawing of one cell to a single class; draw the board at any instant of an animation; end it at once when the player acts, pauses or leaves; respect the phone's "remove animations" setting; then add the win and lose moments, which a tap skips and which never delay a game that was already over.
- **Result obtained:**
  - Layer 4 only: `CellPainter` (the only place that draws a cell), `AnimatedBoardPainter`, `TurnAnimator`, `FloatingPoints`, `EndMoment`, `EndingBoardPainter` and `ConfettiPainter`. The existing painter tests pass unchanged.
  - The result is saved before the moment starts. Working on it uncovered an older fault: a finished game could have replaced the wrong screen while the player was going back.
  - An audit found that pressing Home on the last move played the win sound while the app was leaving; the moment now waits for the player.
- **Modifications made by the team:** Reviewed `TurnAnimator` and `EndMoment`, confirming that any user gesture, pause, or route exit immediately cancels in-flight animation and renders the already-persisted authoritative board state.
- **Lessons learned / limitations found:** Persisting game state before animating and making animations interruptible guarantees visual polish can never lock input or desync the board, while respecting OS reduced-motion accessibility settings.
- **Related commits / PR:** `refactor(ui): draw one cell in its own painter`; `feat(ui): play the animation of each turn on the board`; `test(ui): check the animation of a turn and its sounds`; `fix(ui): keep the floating points visible and in the colours of the theme`; `feat(ui): show how the game ended before the result`; `refactor(audio): drop the game over sound`; `test(ui): check the end of a game and the two kinds of alert card`; `fix(ui): keep the win or lose moment for when the player is back`.

#### Entry 045 — Alert cards and a new set of sounds (client)

- **Date:** 2026-12-11
- **Task / problem:** Alerts covered the controls at the bottom of the screen, and good and bad sounds were hard to tell apart.
- **Tool and model:** Claude Code. Developer sub-agents: Claude Sonnet 5.5 (`claude-sonnet-5-5`) for the cards and the sounds, and Claude Opus 5.5 (`claude-opus-5-5`) for the two kinds of card, all with effort high. Orchestrator: Claude Opus 5.5.
- **Prompt (literal or faithful paraphrase):** AI-written brief (paraphrased): replace every bottom alert with a card above all screens, as wide as its text, that lets touches through and outlives a change of screen; hide the debug label; generate a sound set in which good rises, bad is a low thud and each step of a chain is higher than the last.
- **Result obtained:**
  - `AlertLayer` shows the cards, with a kind for warnings and another for good news, so that only a warning sounds like one. No `SnackBar` is left.
  - 19 effects made by `tool/generate_sounds.py`, with a ladder of eight steps. Unused sounds were deleted, and a test checks that every bundled sound is used.
- **Modifications made by the team:** Tested the `AlertLayer` top overlay cards and the 19 generated marimba-ladder sound effects in the app, kept the distinct rising-tone positive vs low-thud refusal palette, and later extended `AlertLayer` with an animated padlock + confetti unlock celebration (Entry 052).
- **Lessons learned / limitations found:** AI cannot hear synthesized audio directly—verifying WAV envelopes, pitch progression, and subjective clarity by ear on actual playback is essential before shipping sound assets.
- **Related commits / PR:** `feat(ui): show alert cards above every screen and hide the debug label`; `feat(ui): sound a warning with every alert card`; `feat(ui): tell good news from warnings in the alert cards`; `feat(audio): generate the new sound set with a marimba-like ladder`; `feat(audio): point the module sound tables at the new files`; `refactor(audio): stop generating the music loop`.

#### Entry 046 — Volumes, a choice of music, and music without a gap (client)

- **Date:** 2026-12-11
- **Task / problem:** The music was a short synthetic loop that audibly chopped, and the volume was fixed.
- **Tool and model:** Claude Code. Developer sub-agents: Claude Sonnet 5.5 (`claude-sonnet-5-5`) for the settings and Claude Opus 5.5 (`claude-opus-5-5`) for the overlap, both with effort high. Orchestrator: Claude Opus 5.5.
- **Prompt (literal or faithful paraphrase):** AI-written brief (paraphrased): add two volume bars and a choice between three CC0 tracks, saved on the device and applied at once, and keep settings saved by v1.0.0 working; then load each game's sounds when it opens and overlap the music where it repeats, falling back to the plain loop whenever anything goes wrong.
- **Result obtained:**
  - Layer 2: `SetSoundVolume`, `SetMusicVolume` and `ChooseMusic` with their use cases. Layers 3 and 4: the settings screen, `MusicTracks` and three recorded tracks.
  - `SeamlessMusic` gives each loop its own player, fades the new one in over 4 seconds at a repeat or 0.5 at a change of track, and frees the old one.
  - Known limit: after the first overlap the music holds no audio focus, so a call that does not hide the app will not pause it. Tested only against fake players.
- **Modifications made by the team:** Verified the three instrumental tracks (`guitar.ogg`, `uke.ogg`, `piano.ogg`) are CC0 1.0 Public Domain with no vocals, tested track switching and volume controls in Settings, and updated `docs/THIRD_PARTY_NOTICES.md`.
- **Lessons learned / limitations found:** Isolating crossfade logic in `SeamlessMusic` behind a fakeable `LoopBackend` made loop overlap testable without hardware, while reminding us that real OS audio-focus edge cases still need explicit documentation in `KNOWN_ISSUES.md`.
- **Related commits / PR:** `feat(account): add volumes and music track to the settings`; `feat(audio): apply volumes and the music track in the adapters`; `feat(assets): add three music tracks and list their licence`; `feat(settings): add volume bars and a music choice`; `feat(audio): load the sounds of a game when it opens`; `feat(audio): overlap the music where it repeats or changes`.

#### Entry 047 — Outlines, refusals and easier pickup (client)

- **Date:** 2026-12-11
- **Task / problem:** The finger hid the piece, the piece landed where the finger was, and the preview looked the same whether it fitted or not.
- **Tool and model:** Claude Code. Developer sub-agent: Claude Opus 5.5 (`claude-opus-5-5`), effort high. Orchestrator: Claude Opus 5.5.
- **Prompt (literal or faithful paraphrase):** AI-written brief (paraphrased): outline the landing place in solid green when the piece fits and in dashed red when it does not, so that colour-blind players can tell too; lift the piece above the finger at the size of the board and drop it where it is seen; a wrong drop thuds, shakes and flies back, with no text; a swipe in Hexa Merge plays as soon as the finger moved.
- **Result obtained:** `PieceDrag`, `Landing`, `CarriedPieceLayer` and `OutlinePainter`, all in layer 4. The outline and the drop use the same gesture, and the answer comes from the rules through `AllowedGestures`. Drag tests were replaced by tests of the new behaviour.
- **Modifications made by the team:** Tested piece drag-and-drop, lifted offset, solid-green vs dashed-red landing outlines, and immediate Merge swipes in the app and kept the improved ergonomics with no further changes needed.
- **Lessons learned / limitations found:** Evaluating drop placement at the lifted piece's cells rather than under the fingertip—and pairing color with solid-vs-dashed strokes—dramatically improves usability and color-blind accessibility on touchscreens.
- **Related commits / PR:** `feat(ui): outline where a piece lands and refuse a move without a card`; `feat(ui): swipe as soon as the finger moved and nudge a refused swipe`; `feat(ui): carry a piece above the finger at the size of the board`; `feat(ui): pop a piece up when it is picked and send it back when refused`.

#### Entry 048 — Five themes as data (client)

- **Date:** 2026-12-11
- **Task / problem:** A teammate's idea: let the player change the look of the game. The owner asked for Paper, Neon, Candy and Pixel besides today's look.
- **Tool and model:** Claude Code. Developer sub-agent: Claude Opus 5.5 (`claude-opus-5-5`), effort high. Orchestrator: Claude Opus 5.5.
- **Prompt (literal or faithful paraphrase):** AI-written brief (paraphrased): describe each theme as data (colours, finish of the cells, texture), so that no drawing code asks which theme is on; the default must stay exactly as today; save the choice like the music; keep the drawing cheap and the colour-blind marks visible.
- **Result obtained:**
  - `HexaTheme` grew with `CellFinish`, `BoardCues` and `SurfaceTexture`; `hexaThemes` lists the five. A sixth theme is one entry plus its name in the two ARB files, and a test checks that no code outside the theme folder names one.
  - A test compares the default theme with a copy of the old drawing, pixel by pixel. Others check the contrast of every theme.
  - Each kind of cell is drawn once into a picture and reused. The pictures are made again when the app comes back, because Android may throw them away.
- **Modifications made by the team:** Kept Dark Mode plus Paper, Neon, Candy, and Pixel, added Light Mode with variant-milestone unlocks in PR #47, disabled cell marks by default for cleaner faceted hex tiles, and fixed the invisible ChoiceChip checkmark in Entry 052.
- **Lessons learned / limitations found:** Representing themes purely as `HexaTheme` data objects guarded by `theme_rule_test.dart` prevented theme conditionals from leaking into painters, making new themes and unlockable rewards trivial to add.
- **Related commits / PR:** `feat(theme): describe five themes as plain data`; `feat(account): add the theme to the settings`; `feat(theme): lay the texture of the theme over the screens`; `feat(settings): add a theme choice`; `feat(theme): draw cells with the finish of the theme`; `feat(theme): take the colours of the score and the pause menu from the theme`; `fix(theme): draw the pictures again when the app comes back`.

#### Entry 049 — A hint for a player who does not move (client)

- **Date:** 2026-12-11
- **Task / problem:** When the player does nothing for five seconds, show a small hint, different in each game, that any touch hides.
- **Tool and model:** Claude Code. Developer sub-agent: Claude Sonnet 5.5 (`claude-sonnet-5-5`), effort high. Orchestrator: Claude Opus 5.5 (`claude-opus-5-5`).
- **Prompt (literal or faithful paraphrase):** AI-written brief (paraphrased): one Strategy per game, supplied by its module, works out the hint as data only when asked; whether a move fits comes from `AllowedGestures`, never from a rule copied into the screen; the screen adds the timer and the drawing, with no branch on the game, no frames while waiting and no timer left after it closes.
- **Result obtained:**
  - Layer 3: `IIdleHintMapper` with `LinesIdleHint`, `SortIdleHint`, `MergeIdleHint` and `FitIdleHint`, the null object `NoIdleHint`, and the value `IdleHint`. Tests play seeded games and check that every hinted move is one the game accepts.
  - Layer 4: the controller of the wait, the layer that hears every touch without keeping it, and `IdleHintPainter`.
  - Limit to know: to choose the best placement, the Lines hint works out by itself which one completes a line, so that idea is written in two places.
- **Modifications made by the team:** Tested the 5-second idle hints across all four variants and kept the data-driven `IIdleHintMapper` Strategy with its non-intrusive pulse/glow cues and automatic dismissal on touch.
- **Lessons learned / limitations found:** Driving hints from `AllowedGestures` prevented duplicating move-legality checks across layers; the one minor overlap (Hexa Lines prioritizing line-completing placements) was documented openly rather than hidden.
- **Related commits / PR:** `feat(adapters): add idle hints for the four games`; `test(adapters): check every idle hint against the rules of each game`; `feat(ui): show an idle hint over the board and the tray`; `test(ui): check the idle hint in the screen, the painter, every game and every theme`.

#### Entry 050 — Audits of the look and feel, and its diagrams and documents (client)

- **Date:** 2026-12-11
- **Task / problem:** Find the bugs before a person plays it on a phone, check that the architecture still holds, and keep the class diagrams and documents true.
- **Tool and model:** Claude Code. Quality-control sub-agents: Claude Opus 5.5 (`claude-opus-5-5`). Architecture reviewer, and the developer sub-agents for the fixes of the first audit and for the documents: Claude Sonnet 5.5 (`claude-sonnet-5-5`). All with effort high. Orchestrator: Claude Opus 5.5.
- **Prompt (literal or faithful paraphrase):** AI-written briefs (paraphrased): audit the finished code without editing it, looking first for what a player would meet (a frozen or wrong board, lost pieces, silent or stuck music, leaked timers) and for tests that pass for the wrong reason; review the four layers and what a fifth game would need; then bring the class diagram and every document up to date with the code.
- **Result obtained:**
  - Three audits and an architecture review, with no blocker. Two real bugs were found by reading and fixed: the music could stay silent if the app was hidden while the next loop was loading, and in Hexa Merge a thumb resting on the board could cause a swipe that nobody made. The swipe tests had passed for the wrong reason, because the test finger behaves differently from a phone's.
  - The dependency rule, the single engine and the decorators hold. A fifth game still changes no engine, use case or screen.
  - Left for the team, as design decisions: grouping the per-game screen strategies in one value, splitting `AudioBackend` into effects and loop, removing `SettingsView`, which repeats `UserSettings`, and logging a failed animation or move check. `docs/KNOWN_ISSUES.md` lists the main ones.
  - The class diagram matches the code (`check-model.mjs`). New rows in `docs/DESIGN_DECISIONS.md`, all Proposed. The wording of several rejected alternatives is the AI's and the team should read it.
  - Final figures, run by the orchestrator on the finished code: 2,978 tests pass (app 1,134, `hexa_common` 26, `hexa_engine` 322, `hexa_variants` 282, `hexa_application` 147, `hexa_adapters` 1,067); format and analysis clean.
  - Not checked: nothing in this version had run on a phone, and nobody had heard its sounds, when this was written.
- **Modifications made by the team:** Reviewed the three QC audits and architecture review, accepted the remaining design trade-offs documented in `docs/KNOWN_ISSUES.md`, and finalized all ADRs, README diagrams, and `AI_USAGE.md` for presentation delivery.
- **Lessons learned / limitations found:** Synthetic widget-test gestures can pass for the wrong reason compared to real finger movement (as seen in the Merge resting-thumb bug), proving that automated audits and manual playtesting complement each other.
- **Related commits / PR:** `fix(sort): burst on three chips so the last one keeps its colour`; `refactor(rendering): key cell pictures on an enum and use markOn`; `fix(settings): give each volume slider an accessible name`; `test(adapters): prove each event is voiced in one place`; `fix(audio): keep the music that plays until the next loop is ready`; `fix(audio): let a track that failed be chosen again`; `test(audio): link the default settings with the first track and theme`; `fix(ui): follow the moving finger in swipes and carried pieces`; the last `fix(audio)` commits; `fix(ui): poll for the idle hint only while an animation or a held piece blocks it`; and the `docs(...)` commits of the branch.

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
