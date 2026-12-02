# ADR-0003: Adopt the v0 class model as the baseline for contracts

- **Status:** Proposed
- **Date:** 2026-11-28
- **Deciders:** TODO(team)

## Context

A v0 class model of the client exists outside the repository (`diagrams-viewer.html`, marked "private draft, not approved"). It has three diagrams (class, Clean Architecture layers, extensibility) and covers the generic engine (`HexBoard<TCell>`, `GameRulesTemplate<TCell, TMove, TState>`, `GameEngine`, `GameSession`, `GameVariantFactory`, `IPieceSource<TPiece>`, `IScoringPolicy<TState>`, `IProgressModel`). It also covers the generic use cases (`ICommandService<TCommand>`, `IQueryService<TQuery, TResult>`), the AOP decorators, the four variants, and the presentation contracts (`IGameViewModel`, `GameScreenState`, `BoardView`, `CellView`, `BoardGesture`, `IPlayableVariant`, `VariantCatalog`).

§3.1, §4.1 and §7.1 require the team to justify every generic type and responsibility. A baseline the team has not formally adopted cannot be defended.

## Options considered

1. **Adopt v0 as the baseline, with the explicit deviations listed below** — reuses a design that already covers §3.1–§3.5 and the presentation layer. The deviations are recorded here, not made silently in code.
2. **Design the contracts from scratch** — full ownership, but slower, with a high risk of rediscovering the same structure two weeks before the 2026-12-14 deadline.
3. **Use v0 informally, without an ADR** — fast, but the team cannot point to a decision when the jury asks why a type exists.

## Decision

Option 1. The v0 model is the baseline. Its notation is translated to Dart and the following deviations apply:

| # | v0 | In this repository | Why |
| --- | --- | --- | --- |
| D1 | `Promise<T>` | `Future<T>` | Dart equivalent. |
| D2 | `Optional<T>` (own class) | Nullable `T?` | Idiomatic Dart with sound null safety; no extra type to maintain. Revisit only if a "present but null" value is ever needed. |
| D3 | `Result<T, E>` abstract class with `Success`/`Failure` | `sealed class Result<T, E>` with `Success`/`Failure` | Exhaustive `switch` checked by the compiler. |
| D4 | `«interface»` | `abstract interface class` | Dart 3 class modifiers express "contract only". |
| D5 | `CellView { q, r, color, label }` | Add `layers: List<String>` (bottom→top colour tokens, empty by default) | Hexa Sort draws stacks. The generic painter needs the data without a conditional on the variant. |
| D6 | ~~`PrefsProgressRepo` holds `SharedPreferences`~~ | **Withdrawn 2026-12-02.** Repositories use `SharedPreferences` directly, as in the v0 (see ADR-0002). | The team chose to follow the v0 class diagram. |
| D7 | View models are plain classes returning `Future<Result<GameScreenState, AppError>>` | Same, plus the observable port of ADR-0004 | Timer ticks and engine events also change the screen without a user call. |

## Consequences

- Easier: the frontend can start now against the presentation contracts and a fake `IGameViewModel`, in parallel with the engine.
- Harder: v0 is still a draft. Any later change to an engine contract needs its own ADR or an amendment to this one.
- To do once accepted: move the v0 sources into the repository as PlantUML (`docs/diagrams/src/class-diagram.puml`, `clean-architecture-layers.puml`, `extensibility-diagram.puml`) with deviations D1–D7 applied, and export them to `docs/diagrams/img/`.

## AI assistance

Claude Code (Claude Opus 5.5) extracted the class list from the viewer and drafted the deviation table. The team decided to use v0 as the base (2026-11-28) and must review each deviation. AI_USAGE.md entry: pending.
