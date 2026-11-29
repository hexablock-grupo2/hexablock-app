# hexa_engine

Layer 1 (Entities) of HexaBlock Suite: the hex geometry and the single generic game engine that the four variants share.

## Rules

- **Pure Dart.** `pubspec.yaml` has no runtime dependencies, so importing Flutter or any other package does not compile.
- **The engine does not know the variants.** They live in the `hexa_variants` package, which depends on this one and never the other way round (ADR-0002, with layer 1 split into two packages).
- **No nullable types in public signatures.** Absence is `Optional<T>`, and an operation that can fail returns `Result<T, E>`.

## Bounded generics

| Type | Constraint | Why |
| --- | --- | --- |
| `Optional<T>` | `T extends Object` | Forbids `Optional<int?>`, so absence has exactly one representation (`Empty`). |
| `Result<T, E>` | `E extends Object` | A failure always carries a reason. `T` stays open, so `Result<void, E>` works for operations with nothing to return. |

## Commands

Run them from this folder:

```bash
dart pub get
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
```

The package has no tests yet. CI runs `dart test` as soon as a `test/` folder exists.
