/// Layer 1 (Entities) of HexaBlock Suite: the four variants, each one an
/// instance of the single generic engine in `hexa_engine`.
///
/// Pure Dart. Each variant lives in its own folder under `lib/src/`, so a
/// fifth variant adds a folder and edits none of the others.
library;

export 'src/hexa_fit/fit_level.dart';
export 'src/hexa_fit/fit_move.dart';
export 'src/hexa_fit/fit_piece.dart';
export 'src/hexa_fit/fit_piece_placed.dart';
export 'src/hexa_fit/fit_piece_removed.dart';
export 'src/hexa_fit/fit_piece_turned.dart';
export 'src/hexa_fit/fit_rules.dart';
export 'src/hexa_fit/fit_scoring.dart';
export 'src/hexa_fit/fit_state.dart';
export 'src/hexa_fit/hexa_fit_factory.dart';
export 'src/hexa_fit/piece_id.dart';
export 'src/hexa_fit/rotation_direction.dart';
export 'src/hexa_fit/star_thresholds.dart';
export 'src/hexa_lines/colored_piece.dart';
export 'src/hexa_lines/hexa_lines_factory.dart';
export 'src/hexa_lines/line_cleared.dart';
export 'src/hexa_lines/lines_rules.dart';
export 'src/hexa_lines/lines_scoring.dart';
export 'src/hexa_lines/lines_state.dart';
export 'src/hexa_lines/piece_placed.dart';
export 'src/hexa_lines/place_piece.dart';
export 'src/hexa_merge/hexa_merge_factory.dart';
export 'src/hexa_merge/merge_rules.dart';
export 'src/hexa_merge/merge_scoring.dart';
export 'src/hexa_merge/merge_state.dart';
export 'src/hexa_merge/number_tile.dart';
export 'src/hexa_merge/slide.dart';
export 'src/hexa_merge/tile_merged.dart';
export 'src/hexa_merge/tile_spawned.dart';
export 'src/hexa_merge/tiles_slid.dart';
export 'src/hexa_sort/color_stack.dart';
export 'src/hexa_sort/hexa_sort_factory.dart';
export 'src/hexa_sort/place_stack.dart';
export 'src/hexa_sort/sort_level.dart';
export 'src/hexa_sort/sort_rules.dart';
export 'src/hexa_sort/sort_scoring.dart';
export 'src/hexa_sort/sort_stack_source.dart';
export 'src/hexa_sort/sort_state.dart';
export 'src/hexa_sort/stack_completed.dart';
export 'src/hexa_sort/stack_merged.dart';
export 'src/hexa_sort/stack_placed.dart';
export 'src/shared/invalid_level.dart';
export 'src/shared/tile_color.dart';
