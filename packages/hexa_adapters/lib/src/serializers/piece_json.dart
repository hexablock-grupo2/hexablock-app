import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../shared/json_map.dart';
import '../shared/json_support.dart';

// How the parts that several variants share are written as JSON. Not
// exported: only the state serializers use them.

/// The cells [piece] covers, relative to its anchor.
List<JsonMap> pieceToJson(Piece piece) => [
  for (final cell in piece.placedAt(HexCoord.origin))
    {'q': cell.q, 'r': cell.r},
];

/// The piece written in [json], or empty when it is not one: a piece covers
/// at least one cell.
Optional<Piece> readPiece(Iterable<dynamic> json) =>
    switch (readEach(json, _readCoord)) {
      Present(value: final cells) when cells.isNotEmpty => Optional.of(
        Piece(cells),
      ),
      _ => const Optional.empty(),
    };

/// The colour called [json], or empty when there is none with that name.
Optional<TileColor> readColor(dynamic json) =>
    switch (TileColor.values.asNameMap()[json]) {
      final TileColor color => Optional.of(color),
      _ => const Optional.empty(),
    };

Optional<HexCoord> _readCoord(dynamic json) => switch (json) {
  {'q': final int q, 'r': final int r} => Optional.of(HexCoord(q, r)),
  _ => const Optional.empty(),
};
