/// Layer 1 (Entities) of HexaBlock Suite: hex geometry and the single generic
/// game engine shared by the four variants.
///
/// Pure Dart: this package depends on nothing outside itself. The variants
/// live in `hexa_variants`, which depends on this package and never the
/// other way round.
library;

export 'src/core/optional.dart';
export 'src/core/result.dart';
export 'src/geometry/hex_coord.dart';
export 'src/geometry/hex_direction.dart';
