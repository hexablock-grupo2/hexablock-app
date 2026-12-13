# ADR-0005: Render pointy-top hexagons, keep orientation out of the domain

- **Status:** Accepted
- **Date:** 2026-11-28 (amended 2026-12-10, accepted 2026-12-13)
- **Deciders:** MDiSc, manu-neg, marid29

## Context

The statement's mockups (§1.1 to §1.4) are the visual reference for the app. In them, rows of cells are offset horizontally and the Hexa Merge arrows include pure left and right. Both point to **pointy-top** hexagons. The engine's `HexDirection` (`east`, `southEast`, `southWest`, `west`, `northWest`, `northEast`) matches that orientation.

Axial coordinates `(q, r)` are the same for both orientations; only the conversion to and from pixels changes (Red Blob Games, "Hexagonal Grids").

## Options considered

1. **Pointy-top, with the pixel conversion only in layer 4**: matches the mockups and the directions. The domain stays free of pixels and orientation.
2. **Flat-top**: does not match the mockups, and Merge's six directions would no longer include east and west.
3. **Configurable orientation**: flexibility nobody asked for (YAGNI).

## Decision

Option 1. The domain (`hexa_engine`, `hexa_variants`) uses axial coordinates and directions, and never refers to pixels or orientation. Layer 4 converts axial coordinates to pixels and back with a pointy-top layout (`x = √3 · (q + r / 2)`, `y = 1.5 · r`, times the cell size), and uses it for the board painter and for hit-testing: `HexLayout` and `HexBoardPainter` in `lib/frameworks/rendering/`. The formulas cite redblobgames.com/grids/hexagons in a code comment (§7.3).

One piece of layer 3 also knows the orientation: the angle of a `Swipe` is given in screen coordinates on a pointy-top grid (south-east is 60 degrees). The gesture mapper of a variant (`IGestureToMoveMapper`) turns it into a move; the four mappers are in `packages/hexa_adapters/lib/src/variants/<variant>/`.

## Consequences

- Easier: one renderer for the four variants, and screens that look like the statement's reference.
- If the orientation ever changes, only the layer 4 layout and the angle rounding of the gesture mappers change. The engine and the rules stay untouched.
- The layout and the board painter are in `lib/frameworks/rendering/`. `test/frameworks/rendering/hex_layout_test.dart` checks known axial-to-pixel pairs, that converting a cell centre back gives the same cell, and that the largest Hexa Fit figure fits inside the board area.

## AI assistance

Drafted with Claude Code and amended to match the implemented pointy-top rendering boundary. Orientation verified against the statement mockups and accepted by the team (`AI_USAGE.md` Entries 001, 033, 037).
