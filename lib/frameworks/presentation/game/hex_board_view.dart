import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../rendering/hex_board_painter.dart';
import '../../rendering/swipe_angle.dart';
import '../../theme/hexa_theme.dart';

/// The board of every variant: it draws [board] with [HexBoardPainter] and
/// turns taps, swipes and dropped tray items into gestures. It never asks
/// which variant it shows; the variant's gesture mapper decides which
/// gestures are moves.
class HexBoardView extends StatefulWidget {
  const HexBoardView({
    super.key,
    required this.board,
    required this.onGesture,
    this.enabled = true,
    this.trayShapes = const [],
  });

  /// Below this speed a drag is not a swipe (logical pixels per second).
  static const double minSwipeSpeed = 200;

  /// How see-through the preview of a dragged piece is.
  static const double previewOpacity = 0.55;

  final BoardView board;

  /// Receives the gesture the player made.
  final void Function(BoardGesture gesture) onGesture;

  /// Whether the board reacts to the player; it does not while the game waits.
  final bool enabled;

  /// The shapes of the tray items, by index, as offsets from the cell they
  /// are dropped on. While one is dragged over the board, the cells it would
  /// cover are previewed, because the finger hides them.
  final List<BoardView> trayShapes;

  @override
  State<HexBoardView> createState() => _HexBoardViewState();
}

class _HexBoardViewState extends State<HexBoardView> {
  /// The tray item being dragged over the board and the cell under it.
  int? _dragged;
  (int, int)? _hover;

  void _clearPreview() {
    if (_dragged != null || _hover != null) {
      setState(() {
        _dragged = null;
        _hover = null;
      });
    }
  }

  /// The shape of the dragged item moved onto the hovered cell.
  BoardView? _preview() {
    final index = _dragged;
    final hover = _hover;
    if (index == null ||
        hover == null ||
        index < 0 ||
        index >= widget.trayShapes.length) {
      return null;
    }
    return BoardView([
      for (final cell in widget.trayShapes[index].cells)
        CellView(
          q: cell.q + hover.$1,
          r: cell.r + hover.$2,
          color: cell.color,
          label: cell.label,
          layers: cell.layers,
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final board = widget.board;
    final filled = board.cells
        .where(
          (cell) =>
              cell.color.isPresent ||
              cell.label.isPresent ||
              cell.layers.isNotEmpty,
        )
        .length;
    return Semantics(
      label: l10n.gameBoardLabel,
      value: l10n.gameBoardSummary(filled, board.cells.length),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          // The same layout the painter computes, so taps hit the drawn cells.
          final layout = HexBoardPainter.layoutFor(board, size);
          final preview = _preview();
          return DragTarget<int>(
            onWillAcceptWithDetails: (_) => widget.enabled,
            onMove: (details) {
              final box = context.findRenderObject()! as RenderBox;
              final over = HexBoardPainter.cellAt(
                board,
                layout,
                box.globalToLocal(details.offset),
              );
              if (_dragged != details.data || _hover != over) {
                setState(() {
                  _dragged = details.data;
                  _hover = over;
                });
              }
            },
            onLeave: (_) => _clearPreview(),
            onAcceptWithDetails: (details) {
              _clearPreview();
              final box = context.findRenderObject()! as RenderBox;
              final hex = HexBoardPainter.cellAt(
                board,
                layout,
                box.globalToLocal(details.offset),
              );
              if (hex != null) {
                widget.onGesture(PlaceTrayItem(details.data, hex.$1, hex.$2));
              }
            },
            builder: (context, candidates, rejected) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: widget.enabled
                  ? (details) {
                      final hex = HexBoardPainter.cellAt(
                        board,
                        layout,
                        details.localPosition,
                      );
                      if (hex != null) {
                        widget.onGesture(TapCell(hex.$1, hex.$2));
                      }
                    }
                  : null,
              onPanEnd: widget.enabled
                  ? (details) {
                      final velocity = details.velocity.pixelsPerSecond;
                      if (velocity.distance >= HexBoardView.minSwipeSpeed) {
                        widget.onGesture(Swipe(swipeAngleOf(velocity)));
                      }
                    }
                  : null,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CustomPaint(
                    size: size,
                    painter: HexBoardPainter(board: board, theme: tokens),
                  ),
                  if (preview != null)
                    Opacity(
                      opacity: HexBoardView.previewOpacity,
                      child: CustomPaint(
                        size: size,
                        painter: HexBoardPainter(
                          board: preview,
                          theme: tokens,
                          layout: layout,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
