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

## 3. Critical evaluation

> Fill in near the end of the project.

- **Approximate percentage of code with AI assistance:** TODO
- **Cases where AI was wrong or suboptimal, and how we detected and fixed them:** TODO
- **Team reflection on the impact on productivity and quality:** TODO
