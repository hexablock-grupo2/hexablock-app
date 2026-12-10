# Scoring criteria per variant

> Required by §5.1.6: "scoring system per variant based on criteria the team must define and document".
> Each policy is an `IScoringPolicy<TState>` implementation. The engine asks it for the points of each turn and adds them to the game's score ([`GameEngine`](../packages/hexa_engine/lib/src/session/game_engine.dart)); the rules never score.

## Hexa Lines

- Statement baseline: placed cells + line bonus + combo and streak multiplier.
- Our formula, for each turn:

  | What happens in the turn | Points |
  | --- | --- |
  | A piece is placed and no line is completed | `placed cells` |
  | A piece is placed and one or more lines are completed | `placed cells + cleared cells × 10 × multiplier` |

  - Placed cells: the cells of the piece that was placed.
  - Cleared cells: the cells emptied by all the lines completed in the turn, on the three axes. A cell shared by two lines counts once.
  - Multiplier: `lines completed in the turn (combo) + streak bonus`.
  - Streak bonus: the number of previous turns in a row that also completed a line, with a maximum of 4. A turn that completes no line starts the count again from zero.

  | Previous turns in a row that completed a line | 0 | 1 | 2 | 3 | 4 | 5 or more |
  | --- | --- | --- | --- | --- | --- | --- |
  | Streak bonus | 0 | 1 | 2 | 3 | 4 | 4 |

  The cap of 4 applies to the streak bonus only, so the multiplier can still be higher than 5 when several lines are completed at once. With the streak bonus at its maximum of 4, one line gives ×5 and three lines at the same time give ×7.
  Open team decision: whether the cap should apply to the whole multiplier (max ×4) instead.
- Game end: the game is lost when none of the pieces left in the tray fits anywhere on the board. It is endless, so there is no victory. The points of a lost game still count for the best score.
- Stars: none.
- Example: a piece of 3 cells completes 2 lines that together have 17 cells, and the turn before also completed a line.
  - Streak bonus: 1 previous turn in a row, so 1.
  - Multiplier: 2 lines + 1 = 3.
  - Points: `3 + 17 × 10 × 3` = 3 + 510 = **513**.
- Class: [`LinesScoring`](../packages/hexa_variants/lib/src/hexa_lines/lines_scoring.dart) (the streak is kept by [`LinesRules`](../packages/hexa_variants/lib/src/hexa_lines/lines_rules.dart)).

## Hexa Fit

- Statement baseline: stars by number of moves and time.
- Our formula: the points are given all at once, when the level is finished.

  | What the player does | Points |
  | --- | --- |
  | Finishes the level | 1000 |
  | Finishes within the level's moves | 500, plus `400 × moves left ÷ maximum moves` |
  | Finishes within the level's time | 500, plus `400 × time left ÷ maximum time` |

  Divisions are rounded down. Placing, taking off, turning, undoing and redoing a piece are all moves; paused time does not count. The maximum moves and time are in each level's file. Finishing exactly on the maximum is still within it.
- Game end: the level is won when the figure is completely covered. There is no defeat, because the player can take pieces off and try again. Every turn before the last one gives no points.
- Stars, from the points: 1000 points are one star, 1500 two and 2000 three. The extra points never reach 500, so it is always one star for finishing and one for each goal.
- Example, with a level of 10 moves and 60 seconds:

  | Player | Moves | Time | Points | Stars |
  | --- | --- | --- | --- | --- |
  | Ana | 8 | 30 s | 1000 + 580 + 700 = 2280 | 3 |
  | Luis | 10 | 54 s | 1000 + 500 + 540 = 2040 | 3 |
  | Bea | 14 | 30 s | 1000 + 0 + 700 = 1700 | 2 |

- Why points and not only stars: with at most three stars, most results of a level would tie, and the points tell them apart. The points stay on the device, in the player's progress; only the stars are ranked on the leaderboard (see Leaderboards).
- Classes: [`FitScoring`](../packages/hexa_variants/lib/src/hexa_fit/fit_scoring.dart) (points) and [`ScoreStarRating`](../packages/hexa_engine/lib/src/reusable/score_star_rating.dart) (stars).

## Hexa Sort

- Statement baseline: level goals (stacks of 10 same-colour chips cleared).
- Our formula, for each turn:

  | What happens in the turn | Points |
  | --- | --- |
  | A chip moves from one stack to another in the cascade | 1 |
  | A stack gathers 10 chips of one colour on top and is completed | 50 |

  Placing the stack gives no points by itself. The 10 chips of a completed stack are not counted again when they leave the board. If a cascade completes two stacks, it gives 100.
- Game end: the level is won when the number of completed stacks reaches the level's goal. It is lost when the board is full and the goal is not met (a win is checked first). Only a won level is recorded in the progress, so the points of a lost game are not kept.
- Stars: none (§1.5).
- Example: a placed stack sets off two transfers in the cascade. The first moves 3 chips; the second moves 4 chips onto a stack that already has 6 chips of that colour on top, which makes 10, so that stack is completed.
  - Chips moved: 3 + 4 = 7 points.
  - Stacks completed: 1 × 50 = 50 points.
  - Points: 7 + 50 = **57**.
- Class: [`SortScoring`](../packages/hexa_variants/lib/src/hexa_sort/sort_scoring.dart).

## Hexa Merge

- Statement baseline: sum of the values produced by each merge.
- Our formula: for each turn, the sum of the values of the tiles produced by its merges. Two 8s that merge give 16 points. The new tile that appears after the slide gives no points.
- A tile merges at most once per slide, and the pair closest to the edge the tiles move towards merges first. In a line of `2 2 2 2` the result is `4 4` (two merges, 4 + 4 = 8 points); in `2 2 2` it is `4 2` (one merge, 4 points).
- Game end: the game is lost when no slide changes the board. It is endless, so there is no victory. The points of a lost game still count for the best score. A slide that changes nothing is refused and gives no points. The one undo of a game takes back the last move together with its points.
- Stars: none.
- Example: one slide merges `2 + 2` in one line and `8 + 8` in another, and nothing else.
  - Values produced: 4 and 16.
  - Points: 4 + 16 = **20**.
- Class: [`MergeScoring`](../packages/hexa_variants/lib/src/hexa_merge/merge_scoring.dart) (the merges come from the engine's [`MergeSlider`](../packages/hexa_engine/lib/src/reusable/merge_slider.dart)).

## Leaderboards

The value that is ranked depends on the variant:

| Variant | Value ranked | Overall board | Level board |
| --- | --- | --- | --- |
| Hexa Lines | Points | Best game of each player | No levels |
| Hexa Merge | Points | Best game of each player | No levels |
| Hexa Sort | Points | Sum of each player's best points in each level | Best points of the level |
| Hexa Fit | **Stars** | Sum of each player's best stars in each level | Best stars of the level |

- Hexa Fit is ranked by stars, not by points: its points are kept on the device, in the player's progress, and are not sent to the leaderboard.
- Each board entry says whether its value is stars or points.
- A better replay of a level never lowers the best value kept for it.
