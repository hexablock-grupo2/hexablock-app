# Extensibility guide

This guide shows how the app grows without editing the engine (Open/Closed). It has four parts:

1. [A worked example: a fifth game, "Hexa Fill"](#1-a-worked-example-adding-a-fifth-game-hexa-fill)
2. [What does not change, and why](#2-what-does-not-change-and-why)
3. [Small rule changes, with the exact place to change them](#3-small-rule-changes)
4. [Swapping an infrastructure piece](#4-swapping-an-infrastructure-piece)

![Extensibility diagram](diagrams/img/extensibility-diagram.svg)

Layers (see the [README](../README.md#architecture)): layer 1 is `packages/hexa_engine` and `packages/hexa_variants`, layer 2 is `packages/hexa_application`, layer 3 is `packages/hexa_adapters`, and layer 4 is `lib/frameworks/`.

Keep this document true: if a pull request breaks one of these steps, it must update this file.

## 1. A worked example: adding a fifth game, "Hexa Fill"

**Hexa Fill is an example. It is not in the app.** The steps below were tried on a throwaway branch (never merged) with a minimal Hexa Fill, and the file counts come from that trial (see [the trial](#the-trial-what-it-really-touched)).

The rules of the example:

- The board is a hexagon of radius 2. The game offers one colour (red, green or blue) at a time.
- The player taps an empty cell to paint it with the offered colour. A cell may not touch a cell of the same colour. A move that breaks this is refused with the code `same-color-neighbor`.
- Each painted cell gives 10 points. When every cell is painted, the player wins. When the offered colour fits nowhere, the player loses.
- It has no levels, no undo and no timer. It ranks by points and saves the best score, like Hexa Lines.

The game uses the existing cell type `TileColor` as its cell and as its piece, so it needs no new cell class.

### Step 1: layer 1, the game itself

Create a folder `packages/hexa_variants/lib/src/hexa_fill/`. It may import `hexa_engine`, `hexa_common`, `meta` and the shared `TileColor`, and nothing else (an architecture test checks it). Its files:

| File | Class | Implements or extends |
| --- | --- | --- |
| `paint_cell.dart` | `PaintCell` | The move: the cell to paint |
| `fill_state.dart` | `FillState` | `IGameState<TileColor>`: the board and the colour on offer |
| `cell_painted.dart` | `CellPainted` | `GameEvent`: its `name()` is `'cell-painted'` |
| `fill_scoring.dart` | `FillScoring` | `IScoringPolicy<FillState>` |
| `fill_rules.dart` | `FillRules` | `GameRulesTemplate<TileColor, PaintCell, FillState>`: `validate`, `apply`, `evaluate` (and `initialState`) |
| `hexa_fill_factory.dart` | `HexaFillFactory` | `GameVariantFactory<TileColor, PaintCell, FillState, TileColor>` (the Abstract Factory) |

`GameRulesTemplate` also gives the rules a `check(state, move)`. It runs `validate` and nothing else, so the screen can ask "is this move allowed?" without playing it. This is why `validate` only looks: it changes nothing and uses no random numbers. `FillRules` writes no extra code for it.

The factory says everything the engine needs to know, with no `if` on the game:

```dart
final class HexaFillFactory
    extends GameVariantFactory<TileColor, PaintCell, FillState, TileColor> {
  static const GameId id = GameId('hexa-fill');

  @override
  VariantCapabilities capabilities() => VariantCapabilities(); // no undo, no timer

  @override
  HexagonShape createShape() => HexagonShape(_radius);

  @override
  RandomPieceSource<TileColor> createPieceSource(IRandomSource random) =>
      RandomPieceSource(_palette, random);
  // createRules and createScoring build FillRules and FillScoring
}
```

The snippet is abridged. The real class also has a constructor with the radius and the scoring policy, `gameId()`, `levelId()` (empty: no levels), the `@protected` annotations and the colour list `_palette`.

Then add six `export` lines to the barrel `packages/hexa_variants/lib/hexa_variants.dart`, one per file. A test fails if a file of `src/` is not exported there.

### Step 2: layer 3, how the game is saved, drawn and played

Create these files in `packages/hexa_adapters/lib/src/`:

| File | Class | Implements |
| --- | --- | --- |
| `serializers/fill_state_serializer.dart` | `FillStateSerializer` | `IStateSerializer<FillState>`: how a saved game is written and read |
| `variants/fill/fill_cell_view_mapper.dart` | `FillCellViewMapper` | `ICellViewMapper<TileColor>`: which colour name to draw |
| `variants/fill/fill_gesture_mapper.dart` | `FillGestureMapper` | `IGestureToMoveMapper<PaintCell, FillState>`: a tap on a cell becomes a `PaintCell` |
| `variants/fill/fill_panel_mapper.dart` | `FillPanelMapper` | `IGamePanelMapper<FillState>`: the colour on offer, shown as a one-piece tray |
| `variants/fill/hexa_fill_module.dart` | `HexaFillModule` | `IVariantModule<TileColor, PaintCell, FillState, TileColor>`: gathers everything |

The module is the only class layer 4 will see. It states what is particular to the game:

```dart
@override
VariantDescriptor descriptor() => const VariantDescriptor(
  gameId: HexaFillFactory.id,
  hasLevels: false, hasUndo: false, hasRedo: false, timed: false,
  leaderboardUnit: LeaderboardUnit.points,
  maxStars: Optional.empty(),
);

@override
IProgressModel progressModel() => const HighScoreProgressModel();   // best score

@override
ILeaderboardSubmission submission() => _submission;   // EndlessScoreSubmission by default

@override
ITurnAnimationMapper<FillState> animations() =>
    const NoTurnAnimations();   // the new board appears at once

@override
IIdleHintMapper<FillState> hints() => const NoIdleHint();   // no suggestion

@override
Map<String, String> sounds() => const {
  ...commonSounds,
  'cell-painted': 'place',   // event name -> sound file `place.wav`
};
```

Everything else is reused: `HighScoreProgressModel` (best score), `EndlessScoreSubmission` (the leaderboard rule), `EndlessGameFactoryProvider` (a game without levels) and the sounds that already exist.

Add two `export` lines to `packages/hexa_adapters/lib/hexa_adapters.dart`: the serializer and the module. The mappers are not exported.

**Turn animations.** `animations()` is the fourth mapper of the module. It is an `ITurnAnimationMapper<TState>` (Strategy): it gets the state before the turn, the events of the turn and the state after, and answers a `TurnAnimation`, which is plain data (cells that change look, cells that fly, effects, sound cues). The screen plays it; the game and the engine know nothing about it. A game that does not animate answers `NoTurnAnimations`, as above. To animate Hexa Fill, add one file in `variants/fill/`, `fill_turn_animations.dart`, with a class that implements `ITurnAnimationMapper<FillState>` (see `FitTurnAnimations`, the shortest of the four), and return it from `animations()`. It draws its cells with the game's own cell mapper, so they look as on the board.

**Idle hints.** `hints()` is the fifth mapper of the module. It is an `IIdleHintMapper<TState>` (Strategy): it gets the state and the `AllowedGestures` that the game answered for it (the move check), and returns an `IdleHint`, plain data: a tray item that shakes (`wiggle`), cells to light up (`glow`), swipe directions to point at (`swipes`) and whether the turn buttons draw attention (`pulseTurns`). Because it reads what the game allows, a hint mapper does not decide which moves are legal; it only chooses among the legal ones (Hexa Lines also counts the lines that a placement completes, to choose the best one). A game without a hint answers `NoIdleHint`, as above. To hint in Hexa Fill, add `fill_idle_hint.dart` in `variants/fill/` (see `FitIdleHint`, the shortest, or `MergeIdleHint`) and return it from `hints()`. `GameViewModel.idleHint()` asks it and shows nothing while the game is busy, paused or over, or if the mapper fails. The screen needs nothing per game: `IdleHintController` (layer 4) asks `idleHint()` after 5 seconds without a touch and shows the answer for 2.6 seconds, again 8 seconds later, at most 3 times until the player makes a move. Any touch hides it. The tray item shakes (`HintedTrayItem`), the turn buttons pulse (`TurnButtonsHint`), and `IdleHintPainter` lights the cells and draws an arrow for each swipe. With the phone's "remove animations" the item glows and nothing moves. A hint is not shown while a piece is chosen or carried, a turn is animating, or the game is paused, busy or over. The controller looks again every 2 seconds only while an animation or a held piece blocks it; when a move, a pause or the return of the app ends the block, it restarts by itself.

**Sounds.** A sound reaches the player in one of two ways, never both for the same event:

- **An event row.** The module's `sounds()` maps an event name to a sound id, and the sound plays when the event happens (`'cell-painted': 'place'` above). `commonSounds` is the row every game shares (`move-rejected`). Because of a test, a new event name also needs the same row in `AudioEventListener.defaultSounds`, in `packages/hexa_adapters/lib/src/audio/audio_event_listener.dart`: the test checks that this table equals the merged `sounds()` of the modules.
- **A cue of the animation.** The animation says when each sound plays inside the turn (a sound for each step of a chain, for example). The mapper lists every id it may play in its `sounds()`. This is how the four games sound today: their `sounds()` hold only `commonSounds`, and their mappers carry the rest.

A game that only reuses event names that already have a row needs no new row.

### Step 3: layer 4, the registration

1. **The registration line.** In `lib/frameworks/di/variants.dart`, add one line in `registerVariants`. This line registers the game. The order of the lines is the order of the cards on the home screen:

   ```dart
   wiring.register(const HexaFillModule());
   ```

   `VariantWiring.register` does the rest, in the same way for every game: it builds the catalog entry, the use cases wrapped with logging and error handling, the saved-game repository with the sound listener, and the leaderboard rule of the game.

2. **The title and the hint**, in both translation files. In `lib/frameworks/l10n/arb/app_en.arb` (the template: keep the `@key` description) and in `app_es.arb`:

   ```json
   "variantHexaFillTitle": "HEXA FILL",
   "variantHexaFillHint": "Paint every cell, never next to the same colour",
   ```

3. **Their two lines** in `lib/frameworks/l10n/keyed_texts.dart`. The key is `variant.<game id>.title` and `variant.<game id>.hint`:

   ```dart
   'variant.hexa-fill.title': (l10n, _) => l10n.variantHexaFillTitle,
   'variant.hexa-fill.hint': (l10n, _) => l10n.variantHexaFillHint,
   ```

4. **Generate the translations.** Run `flutter gen-l10n` (or `flutter pub get`, which runs it). It rewrites the three files in `lib/frameworks/l10n/generated/`, and they are committed: CI fails if they are out of date.

### Step 4: only if the game needs them

| If the game has… | Then also |
| --- | --- |
| Levels | The level files in `assets/levels/<game id>/`, one JSON file per level, and one line in the `assets:` of the root `pubspec.yaml` (`- assets/levels/<game id>/`). The folders of Hexa Fit and Hexa Sort are listed there. Also an `ILevelReader<TLevel>` and a level class in layer 1 (see `SortLevelReader`, `FitLevelReader`, `SortLevelBuilder` and `FitLevelBuilder`), and `LevelGameFactoryProvider` instead of `EndlessGameFactoryProvider` in the module. Hexa Fill has none of this |
| Animated turns | A class that implements `ITurnAnimationMapper` in `variants/fill/`, returned by `animations()` of the module (see "Turn animations" in step 2). Hexa Fill does not animate |
| Idle hints | A class that implements `IIdleHintMapper` in `variants/fill/`, returned by `hints()` of the module (see "Idle hints" in step 2). Hexa Fill has none |
| A new sound | A file `assets/audio/sfx/<sound id>.wav` (the shipped ones are made by `tool/generate_sounds.py`). The folder is already in `pubspec.yaml`, so no change there. The sound id goes in the module's `sounds()` or in the `sounds()` of its animation mapper. Hexa Fill reuses `place.wav` |
| A new refusal code that should have its own text | A line in `lib/frameworks/l10n/error_texts.dart` and its key in both ARB files. Without it the generic "move refused" text is shown. Hexa Fill's `same-color-neighbor` has no line, so it shows the generic text |
| A new kind of leaderboard result | A new `ILeaderboardSubmission` in layer 3 (there are three) |

The server must also know the game id: it refuses unknown game ids (`unknown-game`), and the app skips a refused game when it syncs. This is a change in the API repository, not here.

### Step 5: tests

A new game adds its own tests, and some existing tests list the games by hand. These are the ones that need a new entry (each fails or goes stale without it):

| Test file | What to add |
| --- | --- |
| `packages/hexa_variants/test/hexa_fill/fill_rules_test.dart` | New. The rules and the scoring, with a fixed colour source and no randomness |
| `packages/hexa_variants/test/shared/variant_factory_contract_test.dart` | One `runContract(name:, gameId:, factory:, nextMove:)` call. It runs the same promises on every variant (same seed gives the same game, a restored game plays the same next turn…) |
| `packages/hexa_variants/test/support/pickers.dart` | A helper that finds a legal move for the contract test (`firstPaintableCell`) |
| `packages/hexa_variants/test/architecture/variant_isolation_test.dart` | The folder `hexa_fill` in the expected set of variant folders. The same test also fails if a `*_factory.dart` has a game id that the contract test does not mention |
| `packages/hexa_adapters/test/variants/variant_modules_test.dart` | A case for the module (its events, a gesture, the cell count, a result), its tray key and its leaderboard unit, plus the sound ids its animation names (`animationSounds`). The test checks that the module lists the rejected move and that every sound it names has a file |
| `packages/hexa_adapters/test/audio/audio_event_listener_test.dart` | The new event in the table of sounds (only if the event name is new) |
| `packages/hexa_adapters/test/variants/turn_animations_test.dart` | An entry in `_games()`, with a fixture of the game (only if the game animates its turns). It plays 200 turns and checks every animation. The new mapper also gets its own test file next to the others (`variants/<game>/<game>_turn_animations_test.dart`) |
| `packages/hexa_adapters/test/variants/idle_hints_test.dart` | An entry in `_games()`, with a fixture of the game (only if the game hints). It plays seeded games and checks that every hint points at an existing tray item, cell and direction, and that asking twice gives the same hint. The new mapper also gets its own test (`variants/<game>/<game>_idle_hint_test.dart`) |
| `test/frameworks/platform/bundled_assets_test.dart` | The module in `_declaredSounds()` and in `_animationSounds()` (only if the game brings a sound). A bundled sound that no module lists makes the test "no unused file" fail |
| `test/frameworks/di/app_start_test.dart`, `app_online_test.dart`, `app_settings_test.dart`, `variants_test.dart` | The number of games is written in them (cards on the home screen, "Play" buttons, and two texts per game): raise it |
| `test/support/game_scripts.dart` | A `GameScript` for the game, in `allGames`, so the app-level tests (sound, saved game, best score) also play it |

If the game has levels, three tests that count the shipped levels change too (see the table in part 3).

### The trial: what it really touched

The steps were tried on the throwaway branch `feat/hexa-fill-rehearsal`. It is not pushed, not merged, and its code is not in this repository. Its result, from `git diff --stat` against the app branch it started from:

`git diff --stat` of `lib`, `packages` and `test`: **32 files changed, 640 insertions, 10 deletions.**

| What | Files | Size |
| --- | --- | --- |
| New files in layer 1 (`hexa_variants/lib/src/hexa_fill/`) | 6 | about 230 lines |
| New files in layer 3 (serializer, three mappers, module) | 5 | about 200 lines |
| Barrels (`hexa_variants.dart`, `hexa_adapters.dart`) | 2 | 6 and 2 lines added |
| `AudioEventListener.defaultSounds` | 1 | 1 line added |
| Layer 4 by hand: `variants.dart`, `app_en.arb`, `app_es.arb`, `keyed_texts.dart` | 4 | 1, 8, 2 and 2 lines added |
| Layer 4 generated by `flutter gen-l10n` | 3 | 26 lines added |
| New test (`fill_rules_test.dart`) | 1 | 70 lines |
| Existing tests that list the games or the counts | 10 | 1 to 31 lines each |
| `pubspec.yaml`, assets | 0 | Hexa Fill has no levels and reuses a sound |

So the game needs **11 new files (plus 1 new test) and 10 edited files that are not tests** (3 of them generated), and 22 lines of registration written by hand outside the new files. The steps above are the whole list: nothing else had to change.

The trial was made before the turn animations and the idle hints existed. Since then, `IVariantModule` has two more methods, `animations()` and `hints()`, so a game adds **two lines to its module** (`NoTurnAnimations` and `NoIdleHint`), and the counts above still hold for a game that neither animates nor hints. We did not run the trial again, so the numbers are from the earlier trial and the new steps are checked against the code only. An animated or hinted game adds one more file for each, and their tests.

After the steps, these commands passed on the trial branch: `dart test` in `hexa_variants` and in `hexa_adapters`, `flutter analyze --fatal-infos`, and `flutter test` (the whole app, with five games on the home screen).

What the trial showed:

- One line registers the game, but it is not the only edit. Every non-test edit outside the new files is **a line or a few lines of registration**: the barrel exports, that line in `variants.dart`, the keys of the texts, and one row in the audio table. The rest is listed in the steps above.
- **The engine, the use cases, the decorators, the repositories, the screens and the painter did not change.**
- The most error-prone part is **the tests that list the games by hand** (the table in step 5). The compiler does not find them, but a test fails when one is missing.

## 2. What does not change, and why

| Does not change | Why |
| --- | --- |
| `HexBoard`, `GameEngine`, `GameSession`, `GameRulesTemplate` | They are generic over `TCell`, `TMove` and `TState` and only call the interfaces (`IGameRules`, `IScoringPolicy`, `IPieceSource`). A test scans the engine and fails on a conditional on a variant or game id (`no_variant_conditionals_test.dart`) |
| The generic use cases (`StartGame`, `ApplyMove`, `UndoMove`, `SetPaused`, `GetActiveGame`…) | They take the game's factory and repository as parameters, so they work with any variant |
| The decorators (`LoggingDecorator`, `ErrorHandlingDecorator`) | They wrap `ICommandService` and `IQueryService`, which every use case implements. `VariantWiring` wraps the use cases of each game the same way |
| Saving, progress, sync and the HTTP client | A game only gives its `IStateSerializer`, `IProgressModel` and `ILeaderboardSubmission` |
| The screens and the board painter | They read what the mappers give: cell views, a panel, gestures and the animation of a turn (`TurnAnimation`, plain data). The painter fits any board to the screen. The move check (`GestureCheck`) asks the game's own gesture mapper and rules, and the idle hints read its answer, so neither needs code per game beyond the game's own mappers. The check asks only about placing tray items and about the six swipes, so a game that is played only by tapping cells (such as Hexa Fill) gets no outline from the check: it still works, because the game decides when the player taps. It can still have a hint, if its mapper does not need the check (the hint of Hexa Fit does not use it) |
| The other four variants | Each variant has its own folder and may not import another (`variant_isolation_test.dart`). A new game adds a folder and edits none |
| The architecture tests | The app test lets only `lib/main.dart` and `lib/frameworks/di/` import `hexa_variants` or name a game id; the new line is in `variants.dart`, which is allowed. Their lists of names only guard the four existing games: a fifth game is not checked by them unless its name is added |

## 3. Small rule changes

Changes the jury is likely to ask for live. Each row names the place and was checked against the code. "Test" is the test that already proves it, or the one that must be updated.

The module constructors take two optional parameters, `submission` and `factories`, so most changes are an argument in `lib/frameworks/di/variants.dart`:

```dart
wiring.register(HexaLinesModule(
  factories: (_) => EndlessGameFactoryProvider(HexaLinesFactory(radius: 5)),
));
```

| Change | Where | Check |
| --- | --- | --- |
| A bigger or smaller board in Hexa Lines | The argument above, or the default `_radius = 4` in `HexaLinesFactory` | `should_build_radius_five_board_when_radius_is_configured` (`hexa_lines_factory_test.dart`) |
| A bigger or smaller board in Hexa Merge | `HexaMergeFactory(radius: 3)` in the `factories` of `HexaMergeModule`, or the default `_radius = 2` | `should_build_radius_three_board_when_radius_is_configured` |
| Another score rule: for example double points | Give the factory a decorated policy: `HexaMergeFactory(scoring: BonusMultiplierScoring<MergeState>(const MergeScoring(), 2))`. `BonusMultiplierScoring` wraps any `IScoringPolicy` (Decorator) | `should_double_the_points_when_scoring_is_a_double_bonus` (`hexa_merge_factory_test.dart`) |
| Hexa Lines: the cleared-cell bonus or the streak cap | `LinesScoring(clearedCellBonus: 20, maxStreakBonus: 2)`, given to `HexaLinesFactory(scoring: …)` | `lines_scoring_test.dart` builds `LinesScoring(clearedCellBonus: 20, maxStreakBonus: 1)` |
| Hexa Lines: other piece shapes | `HexaLinesFactory(catalog: Optional.of([Piece([HexCoord(0, 0), HexCoord(1, 0)])]))`. The default list is `HexaLinesFactory.standardCatalog()` | `should_draw_only_catalog_shapes_when_catalog_is_configured` |
| Hexa Merge: how many undos | `LimitedUndo(moves: 1, uses: 1)` in `HexaMergeFactory.capabilities()`. `descriptor().hasUndo` in `HexaMergeModule` stays true | Tried with `uses: 3`: only `should_allow_one_undo_per_game_when_playing_merge` (`hexa_merge_factory_test.dart`) fails, because it says "one". Update it |
| Hexa Merge: a target tile (victory) | A new rules class that wraps `MergeRules`, and a new factory that uses it. See [a target tile in Hexa Merge](#a-target-tile-in-hexa-merge) | `target_merge_test.dart` (new) |
| A new Hexa Sort level | One new JSON file, no code. See [a new level](#a-new-level) | `shipped_levels_test.dart`, `bundled_assets_test.dart` (counts) |
| A new Hexa Fit level | One new JSON file, no code. See [a new level](#a-new-level) | `shipped_levels_test.dart` |
| A new text in the HUD, the tray or a message | A key such as `stat.streak`, `tray.pieces` or `message.pointsGained`: the new entry in both ARB files (`app_en.arb` keeps the `@key` description) and one line in `lib/frameworks/l10n/keyed_texts.dart`. Then `flutter gen-l10n`. No screen changes. Until the line exists, the screen shows the key itself | `keyed_texts_test.dart` |
| Stars of Hexa Fit | The points of each star are `FitScoring.starLimits` (1000, 1500, 2000). The two goals of a level are its `thresholds` in the level file | `fit_scoring_test.dart` |
| Which results go to the leaderboard | The `submission:` argument of the module: `EndlessScoreSubmission`, `LevelScoreSubmission` or `LevelStarsSubmission`, or a new `ILeaderboardSubmission` | `variant_modules_test.dart` |
| A sound for an event | The module's `sounds()` map (`'cell-painted': 'place'`), and the file `assets/audio/sfx/<id>.wav`. A new event name also needs its row in `AudioEventListener.defaultSounds`. If the event already has a sound in the animation of the game, do not add a row: it would sound twice | `audio_event_listener_test.dart`, `turn_animations_test.dart` (`should_not_voice_an_event_twice_when_its_turn_has_cues` and `should_play_a_cue_when_a_turn_has_an_event_the_table_lacks`) |
| A sound inside a turn animation | A cue in the mapper of the game (`SoundCue`), the id in the `sounds()` of that mapper, and the file `assets/audio/sfx/<id>.wav` | `bundled_assets_test.dart`, and the test of the mapper |
| A new theme | One `HexaTheme` entry in `hexaThemes` (`lib/frameworks/theme/hexa_themes.dart`): colours, cell finish, cues and texture are all data, so no painter or screen changes. Its name goes in the `themeName` select of both ARB files (`app_en.arb`, `app_es.arb`), then `flutter gen-l10n`. Add a `ThemeUnlockRule` in `themeUnlockRules()` (`lib/frameworks/di/variants.dart`) if it should be unlocked by progress or score | `hexa_themes_test.dart` (names in both languages, contrast), `theme_unlock_use_case_test.dart`, and the tests that loop over `hexaThemes` |
| How many times the app repeats a failed network call | `_networkRetries` in `lib/frameworks/di/app_use_cases.dart`. Only Login, SyncProgress, SyncLeaderboard and GetLeaderboard use it | `app_online_test.dart` |
| A new aspect for every use case (a timer, metrics) | A new decorator over `ICommandService` and `IQueryService` in `packages/hexa_adapters/lib/src/decorators/`, and one more wrap in `UseCaseAspects.command` and `UseCaseAspects.query`. No use case changes | the tests of the existing decorators |
| The server address | The build flag `--dart-define=API_BASE_URL=https://…` (see the README). No code changes | `app_start_test.dart` |

A game saved with the old board size is restored by the factory of the new one. We did not try this, so clear the app data of the phone when you test a size change.

### A target tile in Hexa Merge

Hexa Merge is endless today. To win at a target tile, add two classes in `packages/hexa_variants/lib/src/hexa_merge/` and register them. `MergeRules` is `final`, so it cannot be subclassed, and its turn steps are `@protected`. The answer is to wrap it, not to edit it:

- `TargetMergeRules` implements `IGameRules<NumberTile, Slide, MergeState>`. It holds a `MergeRules`, plays the turn with it, and when a tile reaches the target it returns the same turn with `GameOutcome.victory`. Its `check` only passes the question on to the `MergeRules`.
- `HexaMergeTargetFactory` is a `GameVariantFactory` like `HexaMergeFactory`. Its `createRules` returns `TargetMergeRules(MergeRules(...), target)`; the rest is the same as in `HexaMergeFactory`.
- Two `export` lines in `packages/hexa_variants/lib/hexa_variants.dart`.
- The registration, in `lib/frameworks/di/variants.dart`, through the `factories` argument of the module:

  ```dart
  wiring.register(HexaMergeModule(
    factories: (_) => const EndlessGameFactoryProvider(
      HexaMergeTargetFactory(target: 4096),
    ),
  ));
  ```

We tried it on the throwaway branch. The new tests pass (a slide that makes the target wins, a smaller tile goes on, and a whole game with a target of 8 ends in victory), `flutter analyze --fatal-infos` is clean, the other tests of `hexa_variants` and of the whole app still pass, and `HexaMergeFactory` and its tests did not change. The registration above plays the target game in the app. The result view model already has a `victory` flag. The leaderboard rule is not changed: it still sends the game as an endless one with a score.

### A new level

- A Hexa Sort level is a file `assets/levels/hexa-sort/hexa-sort-11.json` with `id`, `gameId`, `order`, `schemaVersion: 1` and a `section` with `radius`, `goals` and `colors`. The folder is already in `pubspec.yaml`.
- A Hexa Fit level is a file `assets/levels/hexa-fit/hexa-fit-16.json` with a `figure` (cells), the `pieces` and the `thresholds` (`maxMoves`, `maxTimeMs`). The total area of the pieces must equal the area of the figure. `FitLevelBuilder` also refuses a repeated piece id or no limits. It does not check that the pieces can really cover the figure: that is for the level designer.
- We tried the Sort level. It is listed and builds into a game with no code change. Four tests that count the shipped levels then fail and must say 11: two in `packages/hexa_adapters/test/levels/shipped_levels_test.dart` (`should_build_every_shipped_level_when_level_files_are_read` and `should_list_levels_from_one_in_play_order_when_files_are_read`) and two in `test/frameworks/platform/bundled_assets_test.dart` (the "25 level files" test and the one that reads every level). Nothing else failed in the full runs of the app and of `hexa_adapters`.
- We did not try the Fit level. Its count tests change in the same way.

## 4. Swapping an infrastructure piece

Each piece is behind a port. To swap it, write a new class for the port and change one place in the composition root (`lib/frameworks/di/`). The inner layers do not notice.

| Piece | Port | Current adapter | New file | Change |
| --- | --- | --- | --- | --- |
| Local storage | `IKeyValueStore` (layer 3) | `PreferencesKeyValueStore` (`shared_preferences`), in `lib/frameworks/platform/` | A class that implements `IKeyValueStore` | The `preferences` default in `AppDrivers`, or the argument a test gives it |
| Secrets (tokens) | `ISecureKeyValueStore` | `SecureStorageKeyValueStore` (`flutter_secure_storage`) | A class that implements it | `secrets` in `AppDrivers` |
| Audio | `ISoundPlayer`, behind `AudioFacade` | `PluginSoundPlayer` over `AudioplayersBackend` (`audioplayers`). The music goes through `SeamlessMusic`, which overlaps the end of a loop with its start over players made by `AudioplayersBackend` | A class that implements `AudioBackend` for another plugin. For the music it implements `LoopBackend`, and `SeamlessMusic` wraps it | `music` and `effects` in `AppDrivers` |
| Bundled files | `IAssetReader` | `BundleAssetReader` | A class that implements it | `assets` in `AppDrivers` |
| Remote server | `IAuthGateway`, `IRemoteProgressGateway`, `ILeaderboardGateway` | `HttpServerGateways` (over `HexaApiClient` and `package:http`) or `OfflineServerGateways` | Another `IServerGateways`, or another `http.Client` | The `switch` on `config.apiBaseUrl` in `AppComposition`, or `httpClient` in `AppDrivers` |
| Levels | `ILevelSource` | `AssetLevelSource` (bundled) and the server's `CachedRemoteLevelSource`, joined by `CompositeLevelSource` | A class that implements `ILevelSource` | The list given to `CompositeLevelSource` in `AppComposition` |
| Logging | `ILogger` (layer 2) | `ConsoleLogger` | A class that implements it | `logger` in `AppDrivers` |

The tests already swap pieces this way: the app tests give `AppDrivers` an in-memory store, a fake HTTP client, a fixed clock and a recording logger.
