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

## 3. Critical evaluation

> Fill in near the end of the project.

- **Approximate percentage of code with AI assistance:** TODO
- **Cases where AI was wrong or suboptimal, and how we detected and fixed them:** TODO
- **Team reflection on the impact on productivity and quality:** TODO
