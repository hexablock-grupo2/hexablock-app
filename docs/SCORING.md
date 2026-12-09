# Scoring criteria per variant

> Required by §5.1.6: "scoring system per variant based on criteria the team must define and document".
> Each policy is an `IScoringPolicy<TState>` implementation; link the class in each section.

## Hexa Lines

- Statement baseline: placed cells + line bonus + combo and streak multiplier.
- Our formula: TODO
- Class: TODO

## Hexa Fit

- Statement baseline: stars by number of moves and time.
- Our formula: the points are given all at once, when the level is finished.

  | What the player does | Points |
  | --- | --- |
  | Finishes the level | 1000 |
  | Finishes within the level's moves | 500, plus `400 × moves left ÷ maximum moves` |
  | Finishes within the level's time | 500, plus `400 × time left ÷ maximum time` |

  Divisions are rounded down. Placing, taking off, turning, undoing and redoing a piece are all moves; paused time does not count. The maximum moves and time are in each level's file.
- Stars, from the points: 1000 points are one star, 1500 two and 2000 three. The extra points never reach 500, so it is always one star for finishing and one for each goal.
- Example, with a level of 10 moves and 60 seconds:

  | Player | Moves | Time | Points | Stars |
  | --- | --- | --- | --- | --- |
  | Ana | 8 | 30 s | 1000 + 580 + 700 = 2280 | 3 |
  | Luis | 10 | 54 s | 1000 + 500 + 540 = 2040 | 3 |
  | Bea | 14 | 30 s | 1000 + 0 + 700 = 1700 | 2 |

- Why points and not only stars: with at most three stars, most players of a level would tie on its leaderboard.
- Classes: [`FitScoring`](../packages/hexa_variants/lib/src/hexa_fit/fit_scoring.dart) (points) and [`ScoreStarRating`](../packages/hexa_engine/lib/src/reusable/score_star_rating.dart) (stars).

## Hexa Sort

- Statement baseline: level goals (stacks of 10 same-colour chips cleared).
- Our formula: TODO
- Class: TODO

## Hexa Merge

- Statement baseline: sum of the values produced by each merge.
- Our formula: TODO
- Class: TODO
