import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../l10n/keyed_texts.dart';
import '../../rendering/hex_board_painter.dart';
import '../../rendering/hex_layout.dart';
import '../../theme/hexa_theme.dart';

/// The tray under the board: the pieces or stacks the player can pick.
///
/// Tapping an item picks it, and a tap on the board then places it. Dragging
/// it onto the board places it where it is dropped. An item that can turn
/// has a button for each direction, clockwise and counterclockwise.
///
/// With [direction] horizontal the items line up in a row that scrolls
/// sideways, under the board: they are dragged up. With it vertical they wrap
/// in rows and the parent scrolls up and down, beside the board: they are
/// dragged sideways. Either way the drag starts across the way the tray
/// scrolls, so scrolling and dragging do not fight.
class GameTray extends StatelessWidget {
  const GameTray({
    super.key,
    required this.tray,
    required this.onSelect,
    required this.onRotate,
    this.enabled = true,
    this.direction = Axis.horizontal,
  });

  /// Size of a hexagon in the drag feedback, in logical pixels.
  static const double feedbackCellSize = 20;

  final TrayView tray;

  /// Picks the item at the index, or clears the choice when it is empty.
  final void Function(Optional<int> index) onSelect;

  final void Function(int index, {required bool clockwise}) onRotate;

  /// Whether the items react to the player; they do not while the game waits.
  final bool enabled;

  /// The way the items line up, which is also the way the tray scrolls.
  final Axis direction;

  List<Widget> _items() => [
    for (var i = 0; i < tray.items.length; i++)
      _TrayItem(
        index: i,
        item: tray.items[i],
        enabled: enabled,
        dragAxis: direction == Axis.horizontal
            ? Axis.vertical
            : Axis.horizontal,
        onSelect: onSelect,
        onRotate: onRotate,
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final l10n = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              keyedText(l10n, tray.key),
              style: TextStyle(
                color: tokens.hudLabel,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            if (direction == Axis.horizontal)
              LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: constraints.maxWidth),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: _items(),
                    ),
                  ),
                ),
              )
            else
              Wrap(alignment: WrapAlignment.center, children: _items()),
          ],
        ),
      ),
    );
  }
}

class _TrayItem extends StatelessWidget {
  const _TrayItem({
    required this.index,
    required this.item,
    required this.enabled,
    required this.dragAxis,
    required this.onSelect,
    required this.onRotate,
  });

  final int index;
  final Axis dragAxis;
  final TrayItemView item;
  final bool enabled;
  final void Function(Optional<int> index) onSelect;
  final void Function(int index, {required bool clockwise}) onRotate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    final piece = _Piece(item: item);
    void toggle() =>
        onSelect(item.selected ? const Optional.empty() : Optional.of(index));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            button: true,
            selected: item.selected,
            enabled: enabled,
            label: l10n.gameTrayPieceLabel(index + 1),
            excludeSemantics: true,
            onTap: enabled ? toggle : null,
            child: Draggable<int>(
              data: index,
              maxSimultaneousDrags: enabled ? 1 : 0,
              // Only a drag across the way the tray scrolls picks the item up.
              affinity: dragAxis,
              dragAnchorStrategy: pointerDragAnchorStrategy,
              feedback: IgnorePointer(
                child: CustomPaint(
                  painter: HexBoardPainter(
                    board: item.shape,
                    theme: tokens,
                    layout: const HexLayout(size: GameTray.feedbackCellSize),
                  ),
                ),
              ),
              childWhenDragging: Opacity(opacity: 0.3, child: piece),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: enabled ? toggle : null,
                child: piece,
              ),
            ),
          ),
          if (item.rotatable)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _RotateButton(
                  tooltip: l10n.gameRotateCounterclockwise,
                  icon: Icons.rotate_left_rounded,
                  onPressed: enabled
                      ? () => onRotate(index, clockwise: false)
                      : null,
                ),
                _RotateButton(
                  tooltip: l10n.gameRotateClockwise,
                  icon: Icons.rotate_right_rounded,
                  onPressed: enabled
                      ? () => onRotate(index, clockwise: true)
                      : null,
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Piece extends StatelessWidget {
  const _Piece({required this.item});

  final TrayItemView item;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    return Container(
      width: 72,
      height: 56,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(tokens.buttonRadius),
        border: Border.all(
          color: item.selected ? tokens.accent : Colors.transparent,
          width: 2,
        ),
      ),
      child: CustomPaint(
        painter: HexBoardPainter(board: item.shape, theme: tokens),
      ),
    );
  }
}

class _RotateButton extends StatelessWidget {
  const _RotateButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<HexaTheme>()!;
    return IconButton(
      tooltip: tooltip,
      icon: Icon(icon),
      color: tokens.hudLabel,
      style: IconButton.styleFrom(minimumSize: const Size.square(48)),
      onPressed: onPressed,
    );
  }
}
