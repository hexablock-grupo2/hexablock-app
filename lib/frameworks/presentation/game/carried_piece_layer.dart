import 'package:hexa_common/hexa_common.dart';
import 'package:material_ui/material_ui.dart';

import '../../rendering/cell_painter.dart';
import '../../rendering/hex_board_painter.dart';
import '../../rendering/outline_painter.dart';
import '../../theme/hexa_theme.dart';
import 'carried_piece.dart';
import 'piece_drag.dart';

/// Draws the tray item that the player carries, over the whole screen. It
/// looks a little transparent and has an outline while it is over the board.
class CarriedPieceLayer extends StatelessWidget {
  const CarriedPieceLayer({super.key, required this.drag});

  static const double _opacityOverBoard = 0.85;

  final PieceDrag drag;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    // So that the screen is not painted again with it.
    return RepaintBoundary(
      child: IgnorePointer(
        child: ListenableBuilder(
          listenable: drag,
          builder: (context, _) => switch (drag.piece) {
            Present(value: final piece) => _draw(piece, tokens),
            Empty() => const SizedBox.shrink(),
          },
        ),
      ),
    );
  }

  Widget _draw(CarriedPiece piece, HexaTheme tokens) {
    final place = drag.drawnPlaceOf(piece);
    return CustomPaint(
      foregroundPainter: drag.showsLanding
          ? OutlinePainter(
              centers: [
                for (final cell in piece.shape.cells)
                  place.centerOf(cell.q, cell.r) -
                      Offset(0, CellPainter.topOf(cell) * place.size),
              ],
              cellSize: place.size,
              fits: piece.landing.fits,
              cues: tokens.cues,
              filled: false,
            )
          : null,
      child: Opacity(
        opacity: drag.showsLanding ? _opacityOverBoard : 1,
        child: CustomPaint(
          size: Size.infinite,
          painter: HexBoardPainter(
            board: piece.shape,
            theme: tokens,
            layout: place,
          ),
        ),
      ),
    );
  }
}
