# ADR-0001: Use Flutter for the client, with everything below the UI in pure Dart packages

- **Status:** Accepted
- **Date:** 2026-11-28 (amended 2026-12-10, accepted 2026-12-13)
- **Deciders:** MDiSc, manu-neg, marid29

## Context

The statement leaves the technology open, but it requires a language with generics (header table) and an Android or iOS executable (§8). The domain layer must have no external dependencies and must be testable in total isolation, without UI or database (§3.4, layer 1). The backend is NestJS (TypeScript) in its own repository; this ADR covers the client only.

## Options considered

1. **Flutter (Dart), one single package**: one `pubspec.yaml`, simple. Con: nothing stops a domain file from importing `package:flutter`, so the dependency rule depends only on discipline and review.
2. **Flutter (Dart), with the layers below the UI in separate pure Dart packages** (no Flutter in their `pubspec.yaml`): the compiler rejects any Flutter import in those layers, and their tests run with `dart test`. Con: several `pubspec.yaml` files and path dependencies.
3. **React Native (TypeScript)**: the same language as the backend. Con: TypeScript generics are erased and structural, so bounded constraints like `TCell extends IMergeable<TCell>` give weaker guarantees; nobody on the team has chosen it for the client.

## Decision

Option 2. The app (layer 4) is a Flutter project at the repository root. Layers 1 to 3 and the shared helpers are five pure Dart packages under `packages/`, used by the app as path dependencies (no Pub workspace):

| Package | What it holds |
| --- | --- |
| `hexa_common` | `Optional<T>` and `Result<T, E>`; depends on nothing |
| `hexa_engine` | The generic engine (layer 1) |
| `hexa_variants` | The four variants (layer 1); depends on the engine, never the reverse |
| `hexa_application` | Use cases and their ports (layer 2) |
| `hexa_adapters` | Interface adapters (layer 3) |

The mapping of every layer to its package is in ADR-0002.

## Consequences

- Easier: "the domain imports no framework" is enforced by the compiler, not only by review. That is a strong argument for the oral defense.
- Easier: tests of layers 1 to 3 run with `dart test`: fast, no device or emulator.
- Harder: six `pubspec.yaml` files (five packages and the app). `CLAUDE.md` lists the commands for both kinds, and CI has one workflow for the packages (`dart-packages.yml`) and one for the app (`flutter-app.yml`).
- Dart `int` cannot implement interfaces, so a cell type that needs a capability wraps it in a value object (`NumberTile` implements `IMergeable` for Hexa Merge).

## AI assistance

Drafted with Claude Code and amended to match the implemented pure Dart package structure. Reviewed and accepted by the team (`AI_USAGE.md` Entries 001, 033, 037).
