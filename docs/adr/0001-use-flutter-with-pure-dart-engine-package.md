# ADR-0001: Use Flutter for the client with the engine in a pure Dart package

- **Status:** Proposed
- **Date:** 2026-11-28
- **Deciders:** TODO(team)

## Context

The statement leaves the technology open but requires a language with generics (header table) and a deliverable Android or iOS executable (§8). The domain layer must have no external dependencies and must be testable in total isolation, without UI or database (§3.4, layer 1). The backend is NestJS (TypeScript) in its own repository; this ADR covers the client only.

## Options considered

1. **Flutter (Dart), one single package** — one `pubspec.yaml`, simple. Con: nothing stops a domain file from importing `package:flutter`; the dependency rule depends only on discipline and review.
2. **Flutter (Dart) + the engine in a separate pure Dart package** (`packages/hexa_engine`, no Flutter in its `pubspec.yaml`) — the compiler rejects any Flutter import in the domain, and engine tests run with `dart test` in seconds. Con: two `pubspec.yaml` files and a path dependency.
3. **React Native (TypeScript)** — the same language as the backend. Con: TypeScript generics are erased and structural, so bounded constraints like `TCell extends IMergeable<TCell>` are weaker guarantees at runtime; nobody on the team has chosen it for the client.

## Decision

Option 2: a Flutter app whose domain layer (the generic engine and the four variants' rules) lives in the pure Dart package `packages/hexa_engine`, consumed by the app through a path dependency. The full folder-to-layer mapping is in ADR-0002.

## Consequences

- Easier: "the domain imports no framework" is enforced by the compiler, not only by review. That is a strong argument for the oral defense.
- Easier: engine and rules tests run with `dart test` (fast, no device or emulator).
- Harder: two places to run `pub get`, analyze and test; `CLAUDE.md` commands must cover both.
- To do once accepted: fill in the stack and commands in `CLAUDE.md`, scaffold the project (plan step 1), and add both packages to CI (needs team approval, CI changes are gated by `CLAUDE.md`).
- Dart `int` cannot implement interfaces, so cell types that need capabilities (for example Hexa Merge with `IMergeable`) wrap it in a value object (`NumberTile` in the v0 model).

## AI assistance

Drafted with Claude Code (Claude Opus 5.5) from the statement, the agentic development guide and the v0 class model. The team decides. AI_USAGE.md entry: pending.
