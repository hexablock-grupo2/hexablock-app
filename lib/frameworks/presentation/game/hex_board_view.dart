import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../rendering/hex_board_painter.dart';
import '../../rendering/hex_layout.dart';
import '../../rendering/swipe_angle.dart';
import '../../theme/hexa_theme.dart';

/// The board of every variant: it draws [board] with [HexBoardPainter] and
/// turns taps, swipes and dropped tray items into gestures. It never asks
/// which variant it shows; the variant's gesture mapper decides which
/// gestures are moves.
class HexBoardView extends StatelessWidget {
  const HexBoardView({
    super.key,
    required this.board,
    required this.onGesture,
    this.enabled = true,
  });

  /// Below this speed a drag is not a swipe (logical pixels per second).
  static const double minSwipeSpeed = 200;

  final BoardView board;

  /// Receives the gesture the player made.
  final void Function(BoardGesture gesture) onGesture;

  /// Whether the board reacts to the player; it does not while the game waits.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final coords = {for (final cell in board.cells) (cell.q, cell.r)};
    return Semantics(
      label: AppLocalizations.of(context).gameBoardLabel,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          // The same layout the painter computes, so taps hit the drawn cells.
          final layout = HexBoardPainter.layoutFor(board, size);
          return DragTarget<int>(
            onWillAcceptWithDetails: (_) => enabled,
            onAcceptWithDetails: (details) {
              final box = context.findRenderObject()! as RenderBox;
              final hex = layout.hexAt(box.globalToLocal(details.offset));
              if (coords.contains(hex)) {
                onGesture(PlaceTrayItem(details.data, hex.$1, hex.$2));
              }
            },
            builder: (context, candidates, rejected) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: enabled
                  ? (details) {
                      final hex = layout.hexAt(details.localPosition);
                      if (coords.contains(hex)) {
                        onGesture(TapCell(hex.$1, hex.$2));
                      }
                    }
                  : null,
              onPanEnd: enabled
                  ? (details) {
                      final velocity = details.velocity.pixelsPerSecond;
                      if (velocity.distance >= minSwipeSpeed) {
                        onGesture(Swipe(swipeAngleOf(velocity)));
                      }
                    }
                  : null,
              child: CustomPaint(
                size: size,
                painter: HexBoardPainter(board: board, theme: tokens),
              ),
            ),
          );
        },
      ),
    );
  }
}
