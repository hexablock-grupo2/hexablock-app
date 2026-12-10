# CLAUDE.md — HexaBlock Suite (game client (mobile app))

Instructions for Claude Code. Loaded at the start of every session. Keep it short; put long material in `docs/` and reference it.

## Context

- University team project (3 students). The team must be able to **explain and defend every line** in an oral exam.
- Source of truth for requirements: the project statement (HexaBlock Suite v1.0) summarized in `docs/` and in the ADRs under `docs/adr/`. If a request contradicts them, say so before doing anything.
- Two repos: game client (mobile app with ONE generic engine + 4 variants) and backend (REST API). This repo is: **game client (mobile app)**.
- Talk to the team in **Spanish**. Code, identifiers, commits, README and docs in **English**.

## Stack and commands

Claude must use exactly these commands. The Flutter SDK is at `/root/HexaBlock/.tools/flutter`: call it by absolute path and never put it on `PATH`. Commands that need the project folder (`flutter test`, `flutter build`, `flutter pub get`) run after a separate `cd` into the folder; chain nothing around them.

- Language / framework: Dart 3.14 / Flutter 3.50.2 stable. Material comes from `package:material_ui`, not `package:flutter/material.dart`. The app is at the repo root; the five pure Dart packages are under `packages/` as path dependencies.
- Install deps: `/root/HexaBlock/.tools/flutter/bin/flutter pub get` (also regenerates l10n from `l10n.yaml`). CI uses `--enforce-lockfile`, so commit `pubspec.lock` when dependencies change.
- Run app / server: `/root/HexaBlock/.tools/flutter/bin/flutter run -d <device-id>` (`flutter devices` lists them). Web: `-d chrome`. The API base URL comes from `--dart-define=API_BASE_URL=<url>`; without it the app runs offline.
- Run all tests: `/root/HexaBlock/.tools/flutter/bin/flutter test`
- Run a single test file: `/root/HexaBlock/.tools/flutter/bin/flutter test test/path/to/file_test.dart`
- Lint / static analysis: `/root/HexaBlock/.tools/flutter/bin/flutter analyze --fatal-infos`
- Format: `/root/HexaBlock/.tools/flutter/bin/dart format .` (CI checks it with `--output=none --set-exit-if-changed`)
- Web build: `/root/HexaBlock/.tools/flutter/bin/flutter build web`. The Android SDK is not installed here, so the APK is built only in CI: a debug APK in the `flutter-app` job (`flutter build apk --debug`) and the release APK in `release.yml` (`flutter build apk --release`, when a `v*` tag is pushed).
- Regenerate translations after editing an ARB: `/root/HexaBlock/.tools/flutter/bin/flutter gen-l10n` (generated files are committed).
- Packages (`packages/<name>`), all with `/root/HexaBlock/.tools/flutter/bin/dart`: `pub get --directory=<abs path>`, `analyze <abs path>`, and `test` after a `cd` into the package.

## Non-negotiable architecture rules

1. **Clean Architecture, 4 layers**, dependencies point inwards only. The domain layer imports nothing from frameworks, UI, DB or network. Folder ↔ layer mapping:
   - layer 4 (frameworks and UI): `lib/` (`lib/frameworks/**`, composition root in `lib/main.dart`);
   - layer 3 (interface adapters): `packages/hexa_adapters`;
   - layer 2 (use cases): `packages/hexa_application`;
   - layer 1 (entities): `packages/hexa_engine` (generic engine) and `packages/hexa_variants` (the four variants; depends on the engine, never the reverse);
   - shared kernel: `packages/hexa_common` (`Optional`, `Result`), usable by every layer and importing nothing from the project.
2. **One generic engine** (client): `HexBoard<TCell>`, `IGameRules<TCell, TMove, TState>`, `GameEngine<...>`, `IPieceSource<TPiece>`, `IScoringPolicy<TState>`, `IProgressModel`. Never duplicate board, rendering, persistence, game flow or use cases per variant. **No conditionals on the variant type** (no `switch`/`if` on game id or concrete rules class) inside the engine or the generic use cases.
3. New variant or rule change = **new classes or configuration**, never edits to the engine (Open/Closed). Keep `docs/EXTENSIBILITY.md` true.
4. **Strategy** and **Abstract Factory** are mandatory; other GoF patterns must be justified, not decorative.
5. **AOP without libraries**: cross-cutting concerns (logging, errors, metrics, auth, cache) are decorators/proxies over the generic use cases. No logger calls inside business code.
6. Bounded generic constraints must be documented in the README with the reason.

## How to work

- **Every agent must follow the project rules.** This applies to every session and sub-agent, now and in the future: this file, `CONTRIBUTING.md`, `commitlint.config.mjs` and `.github/pull_request_template.md`. When briefing an agent that skips this file, include the rules it needs.
- The `orchestrate` skill is optional. Use it only when the team runs `/orchestrate`.
- **Plan first.** For anything non-trivial, propose the design (interfaces, responsibilities, layer, files) and wait for confirmation before writing code.
- Small, reviewable diffs. Do not touch files unrelated to the task.
- Do **not** add dependencies, change the folder structure or modify CI without asking.
- Every code change comes with tests: **AAA** structure, names `should_<expected>_when_<condition>`, engine tested with a **fake cell type**, randomness injected with a **fixed seed**. Test behaviour, not implementation details.
- Run the tests and the linter before saying a task is done, and report the result honestly (including failures).
- Commits: Conventional Commits in English (`feat(engine): ...`). Never push to `main`, never force-push.
- Before any push, PR or merge, check the work against `CONTRIBUTING.md`, `commitlint.config.mjs` and `.github/pull_request_template.md`. Fill in every section of the PR template, and mark items that do not apply.
- If a request for non-trivial work is vague (missing goal, layer, acceptance criteria or scope), first restate it as a structured prompt in the format of `/refine-prompt`, mark inferences as `(inferido)`, and wait for approval. Never change its meaning.
- After an AI-assisted task on logic, architecture, project structure or tests, remind the user to run `/ai-usage-entry`. Queries and tooling setup need no entry.
- If you are unsure or lack context, say so explicitly instead of guessing.

## Where things live

- `docs/adr/` — architecture decisions (read before proposing structural changes)
- `docs/diagrams/` — class, layers and extensibility diagrams (`src/` editable, `img/` exported)
- `docs/specs/` — behaviour specs / use cases
- `AI_USAGE.md` — mandatory AI log
