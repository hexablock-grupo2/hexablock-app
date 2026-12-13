# Documentation index

| Path | Content | Required by the statement? |
| --- | --- | --- |
| `adr/` | Architecture Decision Records (one file per decision, numbered). All are still Proposed: the team has not reviewed them yet | No (strongly recommended) |
| `DESIGN_DECISIONS.md` | Current client design: every decision with its reason, statement section and status | No (base for the README and the defense) |
| `KNOWN_ISSUES.md` | Known problems and limits, open questions for the professor and what is not done | No |
| `EXTENSIBILITY.md` | How to add a fifth game, change a rule and swap an infrastructure piece | Yes (§3.1) |
| `SCORING.md` | Scoring criteria per variant | Yes (§5.1.6) |
| `THIRD_PARTY_NOTICES.md` | Licences of the assets and of the direct dependencies | No |
| `diagrams/img/` | The three SVG drawings embedded in the README and viewer: the unified class diagram (`class-diagram.svg`), `clean-architecture-layers.svg` and `extensibility-diagram.svg` | Yes (§4) |
| `diagrams/viewer.html` | Interactive 3-tab viewer (`Class Diagram`, `Layers`, `Extensibility`): search classes, highlight relations, zoom/pan | No |
| `diagrams/src/` | Sources of the drawings: two hand-written SVG files, the class model `class-model.mjs` and its generated PlantUML copy | Yes (§4) |
| `diagrams/tools/` | Generator and check for the unified class diagram and the viewer (see `diagrams/README.md`) | No |
| `specs/` | Empty for now. It is for behaviour specs or use cases | No |

The three diagrams are `class-diagram`, `clean-architecture-layers` and `extensibility-diagram`. How to read them and how to rebuild the unified class diagram is in [`diagrams/README.md`](diagrams/README.md).

Diagram conventions:

- The class diagram is written once, as a model in `src/class-model.mjs`. Its images, its PlantUML copy and the viewer are generated from it, and a check compares the model with the Dart code.
- The layers drawing and the extensibility drawing are edited by hand in `src/`, and the build copies them to `img/`.
- Commit the source together with the regenerated files, so the pictures and their source never drift apart.
- Every class is coloured by its Clean Architecture layer, and each sheet has a legend.
