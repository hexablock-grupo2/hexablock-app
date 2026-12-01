# Diagrams

| File | What it is |
| --- | --- |
| `viewer.html` | Interactive viewer. Open it in a browser: click a class to highlight its relations and the classes it connects to, or type a class name in the search box. |
| `img/class-diagram.svg` | Class diagram (§4.1), laid out by Clean Architecture layer. Vector image: zoom in as much as needed. |
| `src/class-model.mjs` | **Source of the class diagram.** Every class, attribute, method and relation is written here. |
| `src/class-diagram.puml` | PlantUML copy of the same model, generated. Edit the model, not this file. |
| `tools/` | Generator: lays out the model with [elkjs](https://github.com/kieler/elkjs) and writes the SVG, the PlantUML copy and the viewer. |

## Changing the class diagram

1. Edit `src/class-model.mjs`. The comment at the top explains the format.
2. Rebuild (needs Node.js):

   ```bash
   cd docs/diagrams/tools
   npm ci
   node build.mjs
   ```

3. Commit the model together with the regenerated `img/class-diagram.svg`, `src/class-diagram.puml` and `viewer.html`, so the picture and its source never drift apart.

A small change can reshuffle the whole layout. To look for a layout with fewer crossings, run `ELK_SEARCH=1 node build-class-diagram.mjs ../src/class-model.mjs /tmp/out.svg /tmp/out.puml` and copy the best options into the model's `layout` export. The search tries 120 layouts and takes about 15 to 20 minutes.

`elkjs` is used only to build these documents; the app does not depend on it. License: Eclipse Public License 2.0.
