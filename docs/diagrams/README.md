# Diagrams

| File | What it is |
| --- | --- |
| `viewer.html` | Interactive 3-tab viewer (`Class Diagram`, `Layers`, `Extensibility`). Open it in a browser: search any class, click a class to highlight its relations, zoom (`+`/`-`/`Fit`/`Width`/`100%`) or pan. |
| `img/class-diagram.svg` | The unified class diagram across all four Clean Architecture layers (`Layer 4` at the top down to `Layer 1` at the bottom). Vector image: zoom in as much as needed. |
| `img/clean-architecture-layers.svg` | The four layers as rings, with the ports and the classes that implement them. |
| `img/extensibility-diagram.svg` | The engine, the extension points a variant fills, the four variants and a fifth one that only exists on paper. |
| `src/clean-architecture-layers.svg`, `src/extensibility-diagram.svg` | **Sources of the two drawings above.** Hand-written SVG: edit them with any text or vector editor. The build copies them to `img/`. |
| `src/class-model.mjs` | **Source of the class diagram.** Every class, attribute, operation and relation is written here. |
| `src/class-diagram.puml` | PlantUML copy of the same model, generated. Edit the model, not this file. |
| `tools/` | Generators and the check: they lay out the unified model with [elkjs](https://github.com/kieler/elkjs), write `img/class-diagram.svg`, the PlantUML copy and the 3-tab `viewer.html`, and compare the model with the Dart code. |

## How to read the unified class diagram

- Boxes are colored by layer (`Layer 4` down to `Layer 1`, shown in the legend). A green box is a port: an interface owned by an inner layer and implemented by an outer one.
- A yellow tag over a box names the design pattern that class plays. The table at the bottom lists the patterns in the diagram.
- `Result<T, E>` and `Optional<T>` come from `packages/hexa_common` and are not drawn. `Future<T>` is written `Promise<T>`.
- The uniform realization arrows from every use case to `ICommandService` or `IQueryService` are omitted from the SVG for readability; they remain in the model and are verified by `check-model.mjs`.

## Changing the class diagram

1. Edit `src/class-model.mjs`. The comment at the top explains the format.
2. Compare it with the code (needs Node.js only):

   ```bash
   cd docs/diagrams/tools
   node check-model.mjs
   ```

   The check lists the classes of the diagram that do not exist in the code, the public classes of the code that the diagram does not draw (unless they are listed in `omitted`), stereotypes, type parameters, members and arrows that differ from the code, and forbidden words. It exits with an error if anything differs.
3. Rebuild the unified SVG, `.puml` copy, and `viewer.html` (cleaning up any obsolete split SVGs):

   ```bash
   npm ci
   node build.mjs
   ```

4. Commit `src/class-model.mjs` together with the regenerated `img/class-diagram.svg`, `src/class-diagram.puml` and `viewer.html`, so the pictures and their source never drift apart.

`elkjs` is used only to build these documents; the app does not depend on it. License: Eclipse Public License 2.0.
