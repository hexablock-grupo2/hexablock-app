# ADR-0002: Map the Clean Architecture layers to packages and folders

- **Status:** Proposed
- **Date:** 2026-11-28
- **Deciders:** TODO(team)

## Context

§3.4 requires 4 concentric layers with dependencies pointing inwards only, and §4.2 requires a diagram that places every component in a layer. `CLAUDE.md` rule 1 has the folder-to-layer mapping as `TODO`. ADR-0001 already puts the domain in the pure Dart package `packages/hexa_engine`.

The rule must also hold for the use cases (layer 2) and the interface adapters (layer 3). The two places where Flutter tends to leak inwards are view models (`ChangeNotifier`, see ADR-0004) and repositories built directly on Flutter plugins such as `shared_preferences`.

## Options considered

1. **Only the domain is a package; layers 2–4 are folders in `lib/`** — the least setup. Con: layers 2 and 3 can import Flutter and only review catches it.
2. **Domain and application are pure Dart packages; adapters and frameworks are folders in `lib/`, with an architecture test that guards layer 3** — the compiler protects layers 1 and 2. A plain Dart test fails if any file under `lib/adapters/` imports `package:flutter` or a plugin. Con: one more package; layer 3 relies on a test rather than the compiler.
3. **One package per layer (4 packages)** — the compiler enforces everything. Con: four `pubspec.yaml` files and more wiring for 3 students; layer 4 still needs the Flutter app package anyway.

## Decision

Option 2:

| Layer | Location | Flutter allowed? | May import |
| --- | --- | --- | --- |
| 1 Entities (generic engine + variant rules, scoring, piece sources) | `packages/hexa_engine/lib/` | No (pure Dart package) | nothing outside itself |
| 2 Use cases + ports (`ICommandService`, `IQueryService`, repository/gateway interfaces) | `packages/hexa_application/lib/` | No (pure Dart package) | `hexa_engine` |
| 3 Interface adapters (view models, presenters, mappers, DTOs, serializers, repository implementations over ports, AOP decorators) | `lib/adapters/` | No (guarded by an architecture test) | layers 1–2 |
| 4 Frameworks & drivers (widgets, screens, painter, Flutter plugins, HTTP client, audio, `ChangeNotifier` bridges) | `lib/frameworks/` | Yes | layers 1–3 |
| Composition root (wires the 4 variants and decorators) | `lib/main.dart` + `lib/frameworks/di/` | Yes | everything |

Supporting rules:

- A repository implementation in layer 3 (for example `ProgressRepository`) depends on a small port it declares (for example `IKeyValueStore`). The plugin wrapper that implements that port (for example `SharedPreferencesStore`) lives in layer 4. This changes the v0 model, where `PrefsProgressRepo` held `SharedPreferences` directly (see ADR-0003).
- Tests mirror the location: `packages/*/test/`, `test/adapters/`, `test/frameworks/` (widget tests).
- The architecture test lives in `test/architecture/` and only reads source files; it adds no dependency.

## Consequences

- Easier: in the defense, "show me that the domain does not know Flutter" is answered by the `pubspec.yaml` files, not by a promise.
- Easier: swapping an adapter (`EXTENSIBILITY.md`, "Swapping an infrastructure adapter") touches only layer 4 and the composition root.
- Harder: three `pubspec.yaml` files (two packages + app). Commands in `CLAUDE.md` must run analyze and tests in all three.
- To do once accepted: replace the mapping `TODO` in `CLAUDE.md` rule 1 with a pointer to this ADR, and draw the layers diagram (`docs/diagrams/src/clean-architecture-layers.puml`) from this table.

## AI assistance

Drafted with Claude Code (Claude Opus 5.5). The team decides between the options. AI_USAGE.md entry: pending.
