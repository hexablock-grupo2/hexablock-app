# hexa_common

Language-level helpers that every layer of the client may use: `Optional<T>` and `Result<T, E>`.

## Rules

- **Only types that would make sense in any Dart project.** Nothing about hexagons, games, players or levels. Game concepts, even generic ones such as `HexBoard<TCell>`, belong to `hexa_engine`, and application concepts such as `AppError` belong to `hexa_application`.
- **No dependencies.** Every layer depends on this package, so it depends on nothing, and depending on it never breaks the dependency rule. It works like the standard library: stable, small and with no business rules.
- **No nullable types in public signatures.** Absence is `Optional<T>`, and an operation that can fail for a known reason returns `Result<T, E>`. Both are sealed, so a `switch` must handle every case.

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
dart test
```
