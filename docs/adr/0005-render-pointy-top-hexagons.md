# ADR-0005: Render pointy-top hexagons, keep orientation out of the domain

- **Status:** Proposed
- **Date:** 2026-11-28
- **Deciders:** TODO(team)

## Context

The statement's mockups (§1.1–§1.4) are the visual reference for the app. In them, rows of cells are offset horizontally and the Hexa Merge arrows include pure left and right. Both point to **pointy-top** hexagons. The v0 `HexDirection` enum (`east`, `southEast`, `southWest`, `west`, `northWest`, `northEast`) matches that orientation.

Axial coordinates `(q, r)` are the same for both orientations; only the conversion to and from pixels changes (Red Blob Games, "Hexagonal Grids").

## Options considered

1. **Pointy-top, with the orientation only in the layer 4 renderer** — matches the mockups and the v0 directions. The domain stays orientation-agnostic.
2. **Flat-top** — does not match the mockups, and Merge's 6 directions would no longer include east and west.
3. **Configurable orientation** — flexibility nobody asked for (YAGNI).

## Decision

Option 1. The axial↔pixel conversion (`HexLayout`, pointy-top) lives in `lib/frameworks/` next to `HexBoardPainter` and the gesture hit-testing. The domain never refers to pixels or orientation. The formulas cite redblobgames.com/grids/hexagons in a code comment (§7.3, item 7).

## Consequences

- Easier: one renderer for the four variants; the screens look like the statement's reference.
- If the orientation ever changes, only `HexLayout` changes. The engine, rules and tests stay untouched.
- To do: the `HexLayout` tests check known axial↔pixel pairs and that the round trip is exact at cell centres.

## AI assistance

Claude Code (Claude Opus 5.5) inferred the orientation from the statement's mockups; the team must confirm it against the images. AI_USAGE.md entry: pending.
