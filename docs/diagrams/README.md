# Diagrams

| File | What it is |
| --- | --- |
| `viewer.html` | Interactive 3-tab viewer (`Class Diagram`, `Layers`, `Extensibility`). Open it in any browser: click any class to highlight its direct relations (blue = depends on, green = used by) and inspect attributes, methods, and clickable neighbors; filter by Clean Architecture layer (`L4`–`L1`), or highlight any **Design Pattern or AOP pipeline** from the header menu (`Abstract Factory`, `Strategy`, `AOP`, `State`, `Memento`, `Iterator`, etc.); search by name, zoom (`+`/`-`/`Fit`/`Width`/`100%`) or pan. |
| `img/class-diagram.svg` | Complete Core Architecture Class Diagram across all four Clean Architecture layers (`Layer 4` down to `Layer 1`), showing all 13 design patterns (interfaces + concrete implementations), AOP decorators and pipeline, all 26 Layer 2 use cases and ports, Layer 3 view models/modules/repositories/gateways/audio/levels, and high-level Layer 4 screens and platform adapters (190 classes, 342 relations, omitting low-level widgets, payload DTOs, and composition-root wiring per §4.1). |
| `img/class-<sheet>.svg` | Optional archive of the 17 per-module / per-layer split class sheets (`class-board.svg`, `class-usecases.svg`, `class-variants.svg`, etc.) kept for detailed code-level reference. |
| `img/clean-architecture-layers.svg` | The four layers as rings, with the ports and the classes that implement them. |
| `img/extensibility-diagram.svg` | The engine, the extension points a variant fills, the four variants and a fifth one that only exists on paper. |
| `src/clean-architecture-layers.svg`, `src/extensibility-diagram.svg` | **Sources of the two drawings above.** Hand-written SVG: edit them with any text or vector editor. The build copies them to `img/`. |
| `src/class-model.mjs` | **Source of the class diagram.** Every class, attribute, operation and relation is written here. |
| `src/class-diagram.puml` | PlantUML copy of the same model, generated. Edit the model, not this file. |
| `tools/` | Generators and the check: they lay out the unified model with [elkjs](https://github.com/kieler/elkjs), write `img/class-diagram.svg`, the PlantUML copy and the 3-tab `viewer.html`, and compare the model with the Dart code. |

## How to read the unified class diagram

- Boxes are colored by layer (`Layer 4` down to `Layer 1`, shown in the legend). A green box is a port: an interface owned by an inner layer and implemented by an outer one.
- A yellow tag over a box names the design pattern that class plays. The table at the bottom lists the patterns in the diagram.
- `Result<T, E>` and `Optional<T>` come from `packages/hexa_common` and are not drawn; every Dart `Future<T>` async return type is shown explicitly.
- In line with section 4.1 of the project statement, the diagram focuses on the core domain engine, four variants, application use cases/ports, AOP decorators, and main framework boundaries — omitting low-level Flutter widgets, animation/hint DTOs, and composition-root wiring so every class box remains readable.

## Changing the class diagram

1. Edit `src/class-model.mjs`.
2. Rebuild the unified SVG, `.puml` copy, and interactive `viewer.html`:

   ```bash
   cd docs/diagrams/tools
   npm ci
   node build.mjs
   ```

3. Commit `src/class-model.mjs` together with the regenerated `img/class-diagram.svg`, `src/class-diagram.puml` and `viewer.html`, so the pictures and their source never drift apart.

`elkjs` is used only to build these documents; the app does not depend on it. License: Eclipse Public License 2.0.
