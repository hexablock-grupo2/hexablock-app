/// Layer 1 (Entities) of HexaBlock Suite: hex geometry and the single generic
/// game engine shared by the four variants.
///
/// Pure Dart. The variants live in `hexa_variants`, which depends on this
/// package and never the other way round. `Optional` and `Result` come from
/// `hexa_common`.
library;

export 'src/board/hex_board.dart';
export 'src/board/hex_iterator.dart';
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
export 'src/shared/game_id.dart';
export 'src/shared/game_outcome.dart';
export 'src/shared/level_id.dart';
export 'src/shared/level_progress.dart';
export 'src/shared/player_progress.dart';
export 'src/shared/score.dart';
export 'src/turn/rejection_reason.dart';
export 'src/turn/resolved_turn.dart';
export 'src/turn/state_change.dart';
