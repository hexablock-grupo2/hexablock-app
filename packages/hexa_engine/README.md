# hexa_engine

Layer 1 (Entities) of HexaBlock Suite: the hex geometry and the single generic game engine that the four variants share.

## Rules

- **Pure Dart.** `pubspec.yaml` declares no Flutter and no outer layer, so importing them does not compile. The only package it may depend on is `hexa_common`.
- **The engine does not know the variants.** They live in the `hexa_variants` package, which depends on this one and never the other way round (ADR-0002, with layer 1 split into two packages).
- **No nullable types in public signatures.** Absence is `Optional<T>`, and an operation that can fail returns `Result<T, E>`; both come from `hexa_common`.

## Commands

Run them from this folder:

```bash
dart pub get
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
```

The package has no tests yet. CI runs `dart test` as soon as a `test/` folder exists.
