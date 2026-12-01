# AI Usage

> Required by section 7.2 of the project statement. Every significant use of AI must be logged here.
> The team is responsible for all delivered code and must be able to explain any part of it.
>
> **Scope of the task log.** Following the course professor's guidance, this log covers AI use on what the course evaluates: game and API logic, architecture, generics, patterns, project structure and tests. Queries and tooling setup (GitHub settings, CI housekeeping, repository configuration) also used AI but are not logged task by task.

## 1. Tools used

| Tool | Model / version | Role in our workflow | Used by |
| --- | --- | --- | --- |
| Claude (claude.ai Project chat) | TODO | Architecture tutoring, design review, step-by-step guides | TODO |
| Claude Code (Code tab, Claude Desktop) | Claude Opus 5.5 (`claude-opus-5-5`) | Implementation assistance inside the repo, reviews, repository setup | MDiSc |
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

## 3. Critical evaluation

> Fill in near the end of the project.

- **Approximate percentage of code with AI assistance:** TODO
- **Cases where AI was wrong or suboptimal, and how we detected and fixed them:** TODO
- **Team reflection on the impact on productivity and quality:** TODO
