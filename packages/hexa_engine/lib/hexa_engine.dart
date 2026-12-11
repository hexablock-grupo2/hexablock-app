/// Layer 1 (Entities) of HexaBlock Suite: hex geometry and the single generic
/// game engine shared by the four variants.
///
/// Pure Dart. The variants live in `hexa_variants`, which depends on this
/// package and never the other way round. `Optional` and `Result` come from
/// `hexa_common`.
library;

export 'src/board/hex_board.dart';
export 'src/board/hex_iterator.dart';
export 'src/capabilities/game_event_listener.dart';
export 'src/capabilities/level_unlock_policy.dart';
export 'src/capabilities/progress_model.dart';
export 'src/capabilities/random_seeded.dart';
export 'src/capabilities/random_source.dart';
export 'src/capabilities/redoable.dart';
export 'src/capabilities/timed.dart';
export 'src/capabilities/undoable.dart';
export 'src/contracts/game_rules.dart';
export 'src/contracts/game_rules_template.dart';
export 'src/contracts/game_state.dart';
export 'src/contracts/game_variant_factory.dart';
export 'src/contracts/mergeable.dart';
export 'src/contracts/piece_source.dart';
export 'src/contracts/scoring_policy.dart';
export 'src/contracts/star_rating.dart';
export 'src/events/game_event.dart';
export 'src/events/game_over.dart';
export 'src/events/move_was_rejected.dart';
export 'src/geometry/board_shape.dart';
export 'src/geometry/figure_shape.dart';
export 'src/geometry/hex_axis.dart';
export 'src/geometry/hex_coord.dart';
export 'src/geometry/hex_direction.dart';
export 'src/geometry/hex_line.dart';
export 'src/geometry/hexagon_shape.dart';
export 'src/geometry/piece.dart';
export 'src/reusable/bonus_multiplier_scoring.dart';
export 'src/reusable/cell_merge.dart';
export 'src/reusable/cell_slide.dart';
export 'src/reusable/fixed_piece_source.dart';
export 'src/reusable/high_score_progress_model.dart';
export 'src/reusable/levels_progress_model.dart';
export 'src/reusable/merge_slider.dart';
export 'src/reusable/random_empty_cell_picker.dart';
export 'src/reusable/random_piece_source.dart';
export 'src/reusable/score_star_rating.dart';
export 'src/reusable/slide_outcome.dart';
export 'src/session/game_engine.dart';
export 'src/session/game_result.dart';
export 'src/session/game_session.dart';
export 'src/session/limited_undo.dart';
export 'src/session/play_stats.dart';
export 'src/session/session_phase.dart';
export 'src/session/undo_policy.dart';
export 'src/session/unlimited_undo.dart';
export 'src/session/variant_capabilities.dart';
export 'src/shared/game_id.dart';
export 'src/shared/game_outcome.dart';
export 'src/shared/level_id.dart';
export 'src/shared/level_progress.dart';
export 'src/shared/player_progress.dart';
export 'src/shared/score.dart';
export 'src/turn/game_snapshot.dart';
export 'src/turn/played_turn.dart';
export 'src/turn/rejection_reason.dart';
export 'src/turn/resolved_turn.dart';
export 'src/turn/state_change.dart';
