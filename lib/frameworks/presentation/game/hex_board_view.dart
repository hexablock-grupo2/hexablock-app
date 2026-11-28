import 'package:material_ui/material_ui.dart';

import '../../../adapters/presentation/board_view.dart';
import '../../../adapters/presentation/game/game_view_model.dart';
import '../../rendering/hex_board_painter.dart';
import '../../rendering/hex_layout.dart';
import '../../rendering/swipe_direction_mapper.dart';
import '../../theme/hexa_theme.dart';

/// Interactive board for every variant: draws the [board] with
/// [HexBoardPainter] and turns taps and swipes into cells and directions.
class HexBoardView extends StatelessWidget {
  const HexBoardView({
    super.key,
    required this.board,
    this.onTapCell,
    this.onSwipe,
  });

  /// Below this speed a drag is not a swipe (logical pixels per second).
  static const double minSwipeSpeed = 200;

  final BoardView board;
  final void Function(int q, int r)? onTapCell;
  final void Function(SwipeDirection direction)? onSwipe;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final coords = {for (final cell in board.cells) (cell.q, cell.r)};
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        // Same layout the painter computes, so taps hit the drawn cells.
        final layout = HexLayout.fitting(coords, size);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: onTapCell == null
              ? null
              : (details) {
                  final hex = layout.hexAt(details.localPosition);
                  if (coords.contains(hex)) onTapCell!(hex.$1, hex.$2);
                },
          onPanEnd: onSwipe == null
              ? null
              : (details) {
                  final velocity = details.velocity.pixelsPerSecond;
                  if (velocity.distance < minSwipeSpeed) return;
                  onSwipe!(swipeDirectionFromAngle(velocity.direction));
                },
          child: CustomPaint(
            size: size,
            painter: HexBoardPainter(board: board, theme: tokens),
          ),
        );
      },
    );
  }
}
