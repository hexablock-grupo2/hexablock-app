# Diagrams

| File | What it is |
| --- | --- |
| `viewer.html` | Interactive viewer with one tab per diagram. Open it in a browser: click a class to highlight its relations, type a class name to jump to the sheet that defines it, click a dashed box to open its own sheet. |
| `img/clean-architecture-layers.svg` | The four layers as rings, with the ports and the classes that implement them. |
| `img/extensibility-diagram.svg` | The engine, the extension points a variant fills, the four variants and a fifth one that only exists on paper. |
| `img/class-<sheet>.svg` | The class diagram, split into sheets by package: `shell`, `play`, `drivers`, `presentation`, `modules`, `views`, `storage`, `serializers`, `server`, `levels`, `ports`, `usecases`, `variants`, `moves`, `contracts`, `session`, `board`. Vector images: zoom in as much as needed. |
| `src/clean-architecture-layers.svg`, `src/extensibility-diagram.svg` | **Sources of the two drawings above.** Hand-written SVG: edit them with any text or vector editor. The build copies them to `img/`. |
| `src/class-model.mjs` | **Source of the class diagram.** Every class, attribute, operation and relation is written here. |
| `src/class-diagram.puml` | PlantUML copy of the same model, generated. Edit the model, not this file. |
| `tools/` | Generators and the check: they lay out the model with [elkjs](https://github.com/kieler/elkjs), write the SVGs, the PlantUML copy and the viewer, and compare the model with the Dart code. |

## How to read the class sheets

- Boxes are colored by layer (the legend is on every sheet). A green box is a port: an interface owned by an inner layer and implemented by an outer one.
- A dashed box is a class that lives on another sheet; the sheet is named in brackets.
- A yellow tag over a box names the design pattern that class plays. The table at the bottom of the sheet lists the tags of the sheet.
- `Result<T, E>` and `Optional<T>` come from `packages/hexa_common` and are not drawn. `Future<T>` is written `Promise<T>`.
- The arrows from every use case to `ICommandService` or `IQueryService` are not drawn (a note on the sheet says so); they are kept in the model and checked.

## Changing the class diagram

1. Edit `src/class-model.mjs`. The comment at the top explains the format.
2. Compare it with the code (needs Node.js only):

   ```bash
   cd docs/diagrams/tools
   node check-model.mjs
   ```

   The check lists the classes of the diagram that do not exist in the code, the public classes of the code that the diagram does not draw (unless they are listed in `omitted`), stereotypes, type parameters, members and arrows that differ from the code, and forbidden words. It exits with an error if anything differs.
3. Rebuild:

   ```bash
   npm ci
   node build.mjs
   ```

4. Commit the model together with the regenerated `img/`, `src/class-diagram.puml` and `viewer.html`, so the pictures and their source never drift apart.

A small change can reshuffle a sheet. To look for a layout with fewer crossings, run `ELK_SEARCH=1 ELK_VIEW=<sheet> node build-class-diagram.mjs ../src/class-model.mjs /tmp/out /tmp/out.puml` and copy the best options into that view's `layout` in the model. The search tries a few placements and seeds per sheet.

`elkjs` is used only to build these documents; the app does not depend on it. License: Eclipse Public License 2.0.
