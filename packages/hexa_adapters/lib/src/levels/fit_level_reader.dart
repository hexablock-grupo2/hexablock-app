import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:meta/meta.dart';

import '../dtos/level_dto.dart';
import '../shared/json_support.dart';
import 'level_reader.dart';

/// Reads a Hexa Fit level: the section holds the `figure` (a list of cells),
/// the `pieces` (an `id` and the `cells` of each) and the `thresholds`
/// (`maxMoves` and `maxTimeMs`). [FitLevelBuilder] checks the values.
final class FitLevelReader implements ILevelReader<FitLevel> {
  const FitLevelReader();

  @override
  @useResult
  Result<FitLevel, InvalidLevel> read(LevelDto dto) {
    if (dto.schemaVersion != supportedLevelSchema) {
      return Failure(
        InvalidLevel(
          '${dto.id}: schema version ${dto.schemaVersion} is not supported',
        ),
      );
    }
    final section = dto.section;
    if (section case {
      'figure': final List<dynamic> figure,
      'pieces': final List<dynamic> pieces,
    }) {
      final cells = readEach(figure, _readCoord);
      final fitPieces = readEach(pieces, _readPiece);
      if (cells is Present<List<HexCoord>> &&
          fitPieces is Present<List<FitPiece>>) {
        final builder = FitLevelBuilder(LevelId(dto.id))
            .withFigure(cells.value);
        for (final piece in fitPieces.value) {
          builder.addPiece(piece.id, piece.shape);
        }
        switch (section['thresholds']) {
          case null:
            // Left out: the builder reports the missing star limits.
            break;
          case {'maxMoves': final int maxMoves, 'maxTimeMs': final int millis}:
            builder.withThresholds(
              StarThresholds(
                maxMoves: maxMoves,
                maxTime: Duration(milliseconds: millis),
              ),
            );
          default:
            return Failure(
              InvalidLevel(
                '${dto.id}: thresholds need maxMoves and maxTimeMs '
                'as whole numbers',
              ),
            );
        }
        return builder.build();
      }
    }
    return Failure(
      InvalidLevel(
        '${dto.id}: the section needs a figure and pieces made of '
        '{q, r} cells',
      ),
    );
  }

  static Optional<HexCoord> _readCoord(dynamic item) => switch (item) {
    {'q': final int q, 'r': final int r} => Optional.of(HexCoord(q, r)),
    _ => const Optional<HexCoord>.empty(),
  };

  static Optional<FitPiece> _readPiece(dynamic item) {
    if (item case {'id': final int id, 'cells': final List<dynamic> cells}) {
      if (readEach(cells, _readCoord) case Present(value: final offsets)
          when offsets.isNotEmpty) {
        return Optional.of(FitPiece(PieceId(id), Piece(offsets)));
      }
    }
    return const Optional<FitPiece>.empty();
  }
}
