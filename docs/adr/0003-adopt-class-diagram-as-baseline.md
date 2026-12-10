# ADR-0003: Adopt the class diagram as the baseline for contracts

- **Status:** Proposed
- **Date:** 2026-11-28 (amended 2026-12-10)
- **Deciders:** TODO(team)

## Context

§3.1, §4.1 and §7.1 require the team to justify every generic type and responsibility. A design the team has not formally adopted cannot be defended.

The design started as an off-repository draft of the class model (the "v0"). Its class diagram is now in the repository: the source is `docs/diagrams/src/class-model.mjs`, and the SVG, the PlantUML copy and the viewer are generated from it (`docs/diagrams/README.md`). It is currently version 4. It covers the generic engine, the generic use cases, the AOP decorators, the four variants and the presentation contracts. The layers diagram and the extensibility diagram are not in the repository yet.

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

## Consequences

- Easier: the screens can be built against the presentation contracts and a fake `IGameViewModel`, in parallel with the rest.
- Harder: version 4 of the diagram is behind the code. Where they differ, the code is right until the diagram is redrawn:
  - layer 3 is drawn as `lib/adapters/`, and the code has `packages/hexa_adapters`;
  - the repositories are drawn as `SharedPrefs*Repository` holding `SharedPreferences`, and the code has `Local*Repository` over `IKeyValueStore`;
  - `AudioFacade` is drawn holding an `AudioPlayer`, and the code uses `ISoundPlayer`;
  - the decorators are drawn as `LoggingCommandDecorator`, `AuthorizationCommandDecorator` and `CachingQueryDecorator`; the code has `LoggingDecorator` and `ErrorHandlingDecorator`, which wrap both ports. `UseCaseAspects` wires them in a fixed order: logging outside, error handling inside. The token and its refresh live in `HexaApiClient`, not in a decorator, because the refresh needs the HTTP exchange. There is no caching decorator;
  - the types added in layer 3 since version 4 are not drawn, for example `IObservable`, `ObservableViewModel`, `IVariantModule` with the four variant modules, `ISoundPlayer`, `ISecureKeyValueStore`, `IAssetReader`, `HexaApiClient`, `OfflineServer`, `LevelGameFactoryProvider`, `ILeaderboardSubmission` with its strategies, `SentResultsLedger` and `UseCaseAspects`.
- To do: update the model with these changes, rebuild the diagram, and draw the layers and extensibility diagrams. Any later change to an engine contract needs an amendment to this ADR.

## AI assistance

Drafted with Claude Code and amended to match the code in this pull request. The team decided to use the diagram as the base (2026-11-28) and must review each deviation. `AI_USAGE.md` entry: pending.
