/// Layer 1 (Entities) of HexaBlock Suite: hex geometry and the single generic
/// game engine shared by the four variants.
///
/// Pure Dart. The variants live in `hexa_variants`, which depends on this
/// package and never the other way round. `Optional` and `Result` come from
/// `hexa_common`.
library;

export 'src/board/hex_board.dart';
export 'src/board/hex_iterator.dart';
export 'src/geometry/board_shape.dart';
export 'src/geometry/figure_shape.dart';
export 'src/geometry/hex_axis.dart';
export 'src/geometry/hex_coord.dart';
export 'src/geometry/hex_direction.dart';
export 'src/geometry/hex_line.dart';
export 'src/geometry/hexagon_shape.dart';
export 'src/geometry/piece.dart';
