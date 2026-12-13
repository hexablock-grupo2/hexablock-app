# ADR-0003: Adopt the class diagram as the baseline for contracts

- **Status:** Accepted
- **Date:** 2026-11-28 (amended 2026-12-13)
- **Deciders:** MDiSc, manu-neg, marid29

## Context

§3.1, §4.1 and §7.1 require the team to justify every generic type and responsibility. A design the team has not formally adopted cannot be defended.

The design started as an off-repository draft of the class model (the "v0"). Its focused Core Architecture Class Diagram is now in the repository: the source is `docs/diagrams/src/class-model.mjs`, and the SVG (`docs/diagrams/img/class-diagram.svg`), PlantUML copy (`docs/diagrams/src/class-diagram.puml`), and interactive click-to-highlight viewer (`docs/diagrams/viewer.html`) are generated from it (`docs/diagrams/README.md`). Every drawn class, attribute, method, and return type matches the Dart codebase while omitting low-level Flutter widgets and composition-root wiring per §4.1. The layers diagram (`docs/diagrams/img/clean-architecture-layers.svg`) and the extensibility diagram (`docs/diagrams/img/extensibility-diagram.svg`) are in the repository too.

## Options considered

1. **Adopt the class diagram in `docs/diagrams` as the baseline, and record every deviation here**: reuses a design that already covers §3.1 to §3.5 and the presentation layer. Deviations are written down, not made silently in code.
2. **Design the contracts from scratch**: full ownership, but slower, and it would rediscover the same structure close to the deadline.
3. **Use the diagram informally, without an ADR**: fast, but the team cannot point to a decision when the jury asks why a type exists.

## Decision

Option 1. The class diagram in `docs/diagrams` is the baseline. Its notation is translated to Dart as follows:

| # | Diagram | In the code | Why |
| --- | --- | --- | --- |
| D1 | `Promise<T>` | `Future<T>` | Dart equivalent. The diagram keeps the course notation. |
| D2 | `Optional<T>` | `Optional<T>` in `hexa_common` | Absence is part of the type, and public signatures have no `?`. The earlier idea of replacing it with a nullable `T?` was dropped. |
| D3 | `Result<T, E>` | `sealed class Result<T, E extends Object>` with `Success` and `Failure`, in `hexa_common` | The compiler checks that a `switch` handles both cases. |
| D4 | `«interface»` | `abstract interface class` | Dart 3 class modifiers express "contract only". |
| D5 | `CellView { q, r, color, label }` | Adds `layers: List<String>` (palette tokens, bottom to top; empty by default) | Hexa Sort draws stacks. The generic painter needs the data without a conditional on the variant. |
| D6 | Repositories hold `SharedPreferences` | Repositories save through `IKeyValueStore` of layer 3; layer 4 implements it | Layer 3 stays pure Dart (ADR-0002). The earlier "withdrawn" note for this row is superseded. |
| D7 | View models answer `Promise<Result<T, AppError>>` | The same, and the game view model also implements `IObservable` | Its state changes while an action runs (busy, then the new board), so the screen listens to it (ADR-0004). |
| D8 | `ICommandService<TCommand>`, answers `void` | `ICommandService<TCommand, TResponse>` | A game command answers the game as it is afterwards, because the move that ends a game also deletes the saved game. |

The "Diagram" column is the original draft (v0). The diagram in the repository now shows the "In the code" column.

## Consequences

- Easier: the screens can be built against the presentation contracts and a fake `IGameViewModel`, in parallel with the rest.
- Harder: the diagram must follow the code. A change to a class, a member or a relation needs the model updated and the diagram rebuilt, or the check fails.
- The differences of the old draft are now resolved in the diagram: layer 3 is `packages/hexa_adapters`, the repositories are `Local*Repository` over `IKeyValueStore`, `AudioFacade` uses `ISoundPlayer`, and the two decorators are `LoggingDecorator` and `ErrorHandlingDecorator`, which `UseCaseAspects` wires in a fixed order (logging outside, error handling inside). There is no authorization or caching decorator: the token and its refresh live in `HexaApiClient`, because the refresh needs the HTTP exchange, and the server caches the leaderboard.
- Any later change to an engine contract needs an amendment to this ADR.

## AI assistance

Drafted with Claude Code and amended to match the implemented contracts and focused core class diagram. Reviewed and accepted by the team (`AI_USAGE.md` Entries 001, 033, 037, 052).
